# Interface: map, audit, redesign brief, implementation plan

Read in full: `scripts/ui/{hud,menus,menu,dialogue_ui}.gd`, `autoload/game.gd`, `scripts/player/player.gd`, `scripts/flight/flight.gd`, `scripts/npc/{npc,interactable,pip}.gd`, `scripts/combat/{charge_node,pickup}.gd`. Read in part: `quests.gd` (structure, all titles/stages/pads by script), the UI, launch, credits and end-panel sections of the level scripts, `enemy.gd` damage code, boss property lines, `_test.gd` (every UI use found by search, then read).
Screenshots judged: 43 (list in section 2). Nothing was run.

Tags: **[shot]** seen in a screenshot. **[calc]** derived from code or arithmetic, not seen running. **[engine]** from knowledge of Godot 4.5, check once in the engine. **[proposal]** new design.
Units: UI pixels in the 1600 x 900 base canvas (`project.godot`: stretch `canvas_items`, aspect `expand`). 1080p multiplies by 1.2, a 1280x720 window by 0.8.
`dialogue_ui.gd` is abbreviated `D:`, `hud.gd` `H:`, `menus.gd` `M:`, `menu.gd` `T:` (title), `game.gd` `G:`, `flight.gd` `F:`.

---

## 0. Read this first

### 0.1 Functional bugs found (fix before or with the restyle)
| # | Bug | Where | Effect | Fix |
|---|---|---|---|---|
| U1 | **Shop opens with the mouse captured and hidden** [calc] | `_pick` D:126-133 calls the choice callback (`menus.open("shop")` sets VISIBLE, M:54), then `_show_current` runs out of lines and `_end` D:162 sets CAPTURED. Every shop in the game is opened through a dialogue choice (13 choice rows across 11 levels, no other way in) | No cursor in the shop, and nothing in the shop grabs focus either, so mouse, keyboard and pad have no visible way to buy. Tests miss it because they call `menus.open("shop")` directly | In `_end()` and `_pick()` only capture when no menu is open: `if not get_tree().paused:`. Also grab focus on the first buyable item |
| U2 | **Long choice lists run off the bottom of the screen** [calc] | Panel top is fixed at y 660 (`position (-490,-240)`, D:46) and grows downward. Buttons are about 36 px + 6 gap, first one starts near y 788 | Only options 1 and 2 fit; option 3 is cut; the ship menu (`_on_ship_hatch`) has up to **11 options** late in the game (11 in vesper.gd) so most destinations are invisible. No test ever screenshots a choice list | Anchor the box by its bottom edge and grow up (`grow_vertical = GROW_DIRECTION_BEGIN`); more than 4 options switches to the two-column "Route board" (section 6.3) |
| U3 | Options 10 and 11 have no key | D:144 `keycode - KEY_1`, only 1-9 reach a child | "Fly to Port Halcyon" / "Not yet" unreachable by number | Map KEY_0 to 10; focus navigation for the rest |
| U4 | **"Game saved." is invisible in the pause menu** [calc] | M:150-154 emits `Game.notify`; HUD is pausable, so the label sits at alpha 0 with its tween paused (H:166-168) until the menu closes | No save feedback | Toast layer with `PROCESS_MODE_ALWAYS`, above the menus |
| U5 | "Save could not be loaded." is never shown | T:196 emits `notify` but the title has no HUD | Continue appears dead | Same toast layer on the title |
| U6 | Esc in in-game Settings loses the changes on next start | Esc closes without `Game.save_settings()` (only Back saves, M:170) and closes the whole menu instead of going back | Settings revert after restart | Save on close; Esc = back one level |
| U7 | Dragging the volume slider re-applies the window mode every step | `apply_settings` G:411-414 always calls `window_set_mode(WINDOWED or FULLSCREEN)` | A maximised window is probably restored to normal on every tick [engine] | Split into `apply_audio()` and `apply_video()`; call video only when that setting changes |
| U8 | Buying rebuilds the whole shop | `_buy` ends in `_rebuild()` M:427 | Scroll jumps to top, focus is lost, no buy animation possible | Update the one card and the credit counter in place |
| U9 | Medkit and bolts can be bought when full | M:396-420, no check | Credits wasted | Disable with "FULL" |
| U10 | Blocked hits print a white "0" and a normal hit marker | `damage_number(..., 0.0, false)` from enemy.gd:985, 1000, 1079, crystal_target, titan, executor, liquidator, receiver and others; H:193-195 | Reads as a bug, not as "armoured" | amount 0 = blocked: shield tick, grey marker, no number |
| U11 | Journal left column has no scroll | M:226-268 (only the right column scrolls) | With several active missions plus 60+ finished ones the panel grows past the screen [calc] | Section 6.4 |
| U12 | Marker ids repeat between worlds (`npc_korr`, `ship_hatch`, `npc_ilsa`) | `tracked_marker_node` G:302 only looks up the id | Tracking a mission from another world can point at the wrong Korr or ship | Episode table in 4.5: if the mission belongs to another world, show "Fly to SEREN" instead |
| U13 | No pause in flight | F:400-401: pause only toggles the mouse mode; guns need CAPTURED (F:470) | No pause, no settings, no quit for about a minute; Start on a pad silently disables the guns | Real pause menu (6.11) |
| U14 | Overlapping area titles fight | `show_area` H:181 never kills the last tween (4.5 s long); every intro calls it twice 2.2 s apart (e.g. halcyon.gd:706-708) | First tween fades the second title out early | Keep and kill one tween, or queue |
| U15 | "J Journal  M Map" hint is always on | H:74-77; never hidden | Shows over dialogue, credits and end panels [shot v24, v25, x11] | Belongs inside the mission slip |
| U16 | Title is out of date | T:128 "EPISODE 1  -  VERDANCE", T:140 "1-3 weapons" | Game has 11 episodes and 10 guns | 6.8 |

### 0.2 Rules the new UI must keep (contract)
Everything below is used from outside the UI files. Breaking one breaks levels or tests.

**HUD** (`class_name HUD extends CanvasLayer`, built with `HUD.new()`, `player` set before `add_child`)
- In group `"hud"`. Called through `call_group`: `damage_number(pos: Vector3, amount: float, crit: bool)` (all combat files), `on_player_hurt(amount)` (player.gd:997). Extra parameters must be optional and last.
- `show_area(title)`; title may hold `\n` (second line = subtitle). 62 calls.
- `fade_to(alpha, time := 0.6) -> Tween`; levels do `await hud.fade_to(1.0, 1.0).finished` 64 times. **It must return a tween that really finishes**, not one that is already done or gets killed; a killed tween never emits `finished` and the level hangs on black.
- `fade`: a **ColorRect that is a direct child of the HUD**. Levels write `hud.fade.color.a = 1.0` (10 levels) and hide every other child in launches: `for c in hud.get_children(): if c is Control and c != hud.fade: c.visible = false` (jungle.gd:1140, halcyon 865, tessaly 1202, solenne 1134, embrys 1171, oriel 1217, kaldra 1128, meridian 1052, seren 1323). If `fade` moves under a wrapper, launches go black or lose the fade. Any code that sets `visible = true` on a HUD child later will undo this hide.
- `canvas`: must exist and be a CanvasItem (`hud.canvas.visible = false`).
- `timer_text: String`, `timer_color: Color` (solenne.gd:1539-1583; test prints `timer_text`).

**DialogueUI**
- `start(lines, on_done := Callable())`, `replace_remaining(lines)`, `active: bool`, signal `finished` (no outside listeners).
- Tests drive it by internals: `d._choosing`, `d._index += 1`, `d._show_current()`, `d.choice_box.get_child(0).emit_signal("pressed")` and `.text` (`_test.gd:245-255, 3357`). So: option buttons are **direct children of `choice_box`, option 1 is child 0**, each has a `pressed` signal and a `text`; no headers or spacers inside `choice_box`; `_show_current()` must work synchronously; `active` must turn false in the same call that ends the talk (exit animation may run after).
- Old buttons must leave `choice_box` at once (`remove_child` then `queue_free`), or child 0 is a dying button.
- Entries are Array, Dictionary or Callable; a Callable may call `replace_remaining`, `start` again, or change scene.

**GameMenus**
- `player`, `shop_title`, signals `quit_to_menu`, `closed` (nobody listens to `closed`), `is_open()`, `open(kind)` for "pause", "settings", "journal", "map", "shop", `close()`.
- `get_parent()` must be the level: `map_info()` -> `{title, half, places: [[name, Vector2]]}` and `map_color(x, z)` exist in 10 levels; Verdance uses the fallback at M:299-332.
- `is_open()` must be true/false in the same frame as `open()`/`close()`. Levels gate `player.controls_enabled` on it, with a 0.25 s cooldown (jungle.gd:626-630).
- `static build_settings_controls(parent)` is called by the title (T:226).
- `const SHOP` ids equal `Game.upgrades` keys.

**Levels**: haven `_credits` (null test), `_credits_skip` (test writes it), `close_credits()`, `_sides_done()`; vesper `_end_panel`, `close_end_panel()`, `_sides_done()`.

**Boss bar source**: first node in group `boss`, polled: `active, display_name, hp, max_hp, shield, max_shield, shield_hint`. **Enemy bars**: group `enemy`: `last_hit, elite, cfg.height, hp, max_hp, display_name`.

**Timing**: tests take shots 0.3 s after opening dialogue, journal or shop, 0.5 s after the map. Keep every entrance at or under 0.25 s.

### 0.3 The one trap when moving from drawing to Controls
Player look comes through `_unhandled_input` mouse motion (player.gd:239-246). In captured mode Godot still offers the event to the Control under the screen centre [engine]. **Every HUD Control must have `mouse_filter = IGNORE`**, including containers, labels, texture rects and anything a Theme creates. One missed node kills mouse look or dialogue clicks. Add a check (section 7.9, item 3).

---

## 1. Map of what exists

### 1.1 In-level HUD: `scripts/ui/hud.gd`, layer 5, pausable
Every level builds it in `_build_ui()` (jungle.gd:569, halcyon 459, tessaly 862, solenne 868, embrys 872, oriel 936, kaldra 847, meridian 785, seren 1023, haven 817, vesper 742) with DialogueUI (layer 8) and GameMenus (layer 10). Credits and end panels are layer 50.
"Drawn" = immediate drawing on `canvas` in `_draw_hud` (H:225), redrawn every frame (H:222). All drawn parts vanish at once when `player.controls_enabled` is false (dialogue, menus, 0.25 s after either).

| Element | Shows | Built / drawn | Rect or position | Updated by |
|---|---|---|---|---|
| Level badge | "LV" 13 px, number 24 px, XP arc | `_draw_stats` 307-314 | circle c (56,60) r 28 | polls `Game.level, xp, xp_for_next()` |
| Name, health | "JAX VEGA" 15; bar; "n / max" 13 | 315-320 | bar (98,56) 300x16; green over 30%, red under | polls `Game.health, max_health` |
| XP bar (second copy of the arc) | no label | 321 | (98,78) 300x5 | polls |
| Credits | yellow dot + "n credits" 18 | 322-324 | (106,104) | polls |
| Weapon panel | name 20, one bar 290x9, one status line 13 | `_draw_weapon` 326-369 | right 30, bottom 30, 570x100 | polls `player.current_weapon`, `heat, overheated, phaser_energy, _fire_cd, prism_charge, grav_ready(), grav_ready_fraction(), disc_ready()`, `Game.thorns` |
| Weapon slots | ten 12 px codes "1 BLAS" ... "0 DISC" | 370-378 | every 46 px | polls `Game.weapons` |
| Gadget lines | F HAMMER, G TETHER, H UPLINK, SPC GLIDE / UPDRAFT, 12 px | 379-389 | right column of the panel | flags `tether, uplink, glider`; `tether_target, uplink_target, gliding, in_updraft` |
| Compass | 8 points, +/-1.2 rad window, objective diamond | `_draw_compass` 391-410 | 520x30 at top centre, y 20 | `player.yaw`, `Game.tracked_marker_node()` |
| Waypoint | orange diamond + metres, clamped to 60 px margins | `_draw_waypoint` 418-436 | world; hidden under 3 m | same node, +2.6 m up |
| Enemy bars | 70x7 (elite 120x7), name if elite or under 15 m | `_draw_enemy_bars` 438-452 | world, `cfg.height + 0.7` | shown 6 s after a hit and within 40 m |
| Boss bar | name 20, hp 640x14, shield 640x8, hint 15 | `_draw_boss` 454-468 | top centre, y 84-128 | polls group `boss` |
| Timer | 34 px | 236-237 | baseline y 150, centred | `timer_text`, `timer_color` |
| Damage numbers | 18 px, crit 22 px with "!" | `damage_number` 193, `_draw_numbers` 470 | world, rises 1.2 m/s, 0.9 s | `call_group` |
| Crosshair | crossbow ring, phaser brackets, everything else a cross; dot if unarmed | `_draw_crosshair` 483-502 | screen centre; gap 12, aiming 8 | `current_weapon`, action `aim` |
| Hit marker | gold X, 0.15 s | 503-506 | centre | any `damage_number`, even 0 |
| Tether target | teal ring + "G  TETHER" / "G  PULL" | `_draw_tether_target` 276-296 | world | `player.tether_target`, flag `tether` |
| Uplink target | orange corners + "H  HACK" / "H  JAM"; bar + "HACKING" | `_draw_uplink_target` 243-274 | world | `player.uplink_target`, `pip.is_hacking(), hacking, hack_progress()` |
| Mission tracker | title 22 orange caps, objective 19, key hint 14 | `_ready` 59-77, `_refresh_objective` 149 | top right, 440 wide, right aligned | signal `quest_updated` + text compare every frame 218-221 |
| Prompt | "[E]  " + text, 22 | 79-85, 213-217 | centre, +90 | polls `player.focus.prompt` |
| Subtitle | "Speaker: line", 20 | 87-110, `show_subtitle` 173 | (420,690) 760 wide, grows down; time 2.5 s + 0.055/char | signal `subtitle` (`Game.say`, 200 calls; longest line 158 chars) |
| Notification feed | up to 5 coloured lines, 20 | 112-117, `show_notification` 158 | (28,190) 620 wide; 0.25 in, 5.0 hold, 0.8 out | signal `notify` (about 106 call sites, 25+ different colours, longest 171 chars) |
| Area title | 44, up to two lines same size | 119-126, `show_area` 181 | centre, y 150, 900 wide; 0.8 / 2.5 / 1.2 s | direct calls |
| Hurt vignette | red radial; pulses under 30% health | 41-57, 205-210 | full screen | `on_player_hurt`, polls health |
| Fade | black | 128-133, `fade_to` 188 | full screen | direct calls |

Not shown anywhere: dodge cooldown (0.65 s), tether hang time (3.5-6.5 s), direction of damage, new-weapon moment, level-up moment (`Game.level_up` has no listener), saving, checkpoint set, off-world objective. `Game.stats_changed` also has no listener: the HUD polls everything. `Game.cycle_tracked()` (G:313) is never called, and action `reload` (R) is bound but never read.

### 1.2 World-space text (Label3D)
- `Build.label` (build.gd:133): pixel 0.006, 12 px outline, billboard, engine font. About 90 floating signs, listed per level in the level notes.
- NPC name + title (npc.gd:35-38): 36 px at 2.25 m, visible under 9 m; marker "!" yellow or "?" cyan, 110 px at 2.75 m, bobbing, from `marker_check`. Not hidden in dialogue: they fill the screen when the camera is close [shot v04_rina, x11].
- Lien tower label switches to "LIEN TOWER  (OURS)".

### 1.3 Dialogue: `scripts/ui/dialogue_ui.gd`, layer 8, ALWAYS
Panel 980 x 190 min at (310,660), dark with orange top line (D:33-47). Speaker 24 px in caps, colour from `SPEAKER_COLORS` (only 7 of 42 named speakers: Jax, Pip, Dez, Oona, Kito, Ilsa, Bo; the rest light grey). Text 22 px, typed at 0.018 s/char, minimum 0.25 s (D:122). Choices are buttons 20 px, first focused, "  1.  text" (D:93-110). Hint 14 px. No portrait, no camera move, no entrance.
Input (`_unhandled_input` D:139): interact, jump, fire or Enter = finish typing, then next line. Choices: keys 1-9, focus + ui_accept, mouse.
The tree is not paused; the level freezes the player through `controls_enabled`.
Data: 31 choice blocks; about 60 lines start with a stage direction in brackets, 21 of them "(over comms)"; longest line 275 characters (Rina), which is 4 lines at the current size.

### 1.4 Menus: `scripts/ui/menus.gd`, layer 10, ALWAYS, pauses the tree
`open(kind)` (M:50) sets `current`, pauses, frees the mouse, plays `ui`, `_rebuild()` (M:81). One dark panel: 1100x760 for journal, map, shop; 560x600 for pause, settings. No animation.
| Screen | Function | Content | Notes |
|---|---|---|---|
| Pause | 143-161 | Level, credits, time; Resume, Journal, Map, Settings, Save Game, Save and Quit | focuses Resume |
| Settings | 167-217 | see section 3 | no focus set |
| Journal | 220-282 | active missions (title, summary, objective, Track button), finished titles as one paragraph; Records (datapads found), level, XP, robots | `> ` marks the tracked one; no focus |
| Map | 285-359 | 200x200 image from `map_color`, places (dot + 15 px name), orange diamond, cyan arrow | 40,000 script calls on first open, on the main thread; cached per level |
| Shop | 362-427 | `SHOP` (18 rows, hidden until owned), two columns, text + full-width Buy | all 44 ranks cost 8,785 credits |
Input (M:68): pause closes; journal and map toggle or switch (not from the shop). B on a pad does nothing. Also opened by window focus loss (`_notification` in each level).

### 1.5 Title: `scripts/ui/menu.gd` (scene `scenes/menu.tscn`)
Left gradient, title 92 px at (90,110), "EPISODE 1  -  VERDANCE" 28 px, buttons 380x58 at (96,320): Continue (if save), New Game (confirm if save), Settings, Quit; one 15 px line of controls at the bottom. Focus is set on the main buttons only, not on the confirm or settings views.

### 1.6 Built inside other scripts
- **Flight** F:355-393: `info` label 22 px at (40,30) with ASCII bar `"|||||||||."`, raiders count and a permanent controls line; `crosshair` a "+" label 34 px; `center_label` 26 px at the bottom, 1100 wide, for speech (`_say`); `fade`; enemy tags are Labels "[    ]" (`_target_tag() -> Label` F:294, `_place_tag(l: Label, ...)` F:305, cast `(r["tag"] as Label)` F:567, 599, 627, 635). End tally is one spoken line (F:681). No boss bar for the gunship, no progress, no boost gauge.
- **Credits** haven.gd:1443-1514: layer 50, 0.88 black, scroll 34 s, "E / Space to skip". Then `_show_end_panel` 1523-1577 (720x520). `close_credits` 1579.
- **Episode 11 end panel** vesper.gd:1393-1458 (720x500): a copy of the same code with blue instead of orange. `close_end_panel` 1460.
- **Other nine episodes have no ending screen at all.** The last mission completes inside `_launch`, 0.8 s before the fade, so "Mission complete" is hidden with the rest of the HUD.
- Player.gd builds no UI. Its only text is the out-of-bolts notice (570).

### 1.7 What `_test.gd` looks at
Only: `w.dialogue.active / _choosing / _index / _show_current() / choice_box.get_child(0)(.text)`; `w.menus.open/close/is_open`; `w.hud.timer_text` (printed); `w._credits`, `_credits_skip`, `close_credits()`, `close_end_panel()`, `_sides_done()`, `Input.mouse_mode` (printed). Flight test reads `state, dist, hull, raiders, gunship, bolts, shots, pos2, downed, spawned, turrets_down, shield_resets`, no UI nodes. **Never captured or checked: title, pause, settings, any choice list, travel list, credits past the first seconds.**

---

## 2. Honest review of the current screens
Looked at: s05, s24, s28, s29, g19, g20, g31, w12, w16, w17, w18, 01, 07, 08, 12, 14, 15, 16, 17, 19, 22, f_active_2, 3, 5, 6, t15, t23, e16, h20, k31, m28, s27, v04, v05, v14, v15, v24, v25, v27, v28, x02, x05, x11.
Title, pause, settings and choice lists have no screenshot, so those comments come from code.

**Overall:** clean, consistent and readable enough to play, but it is a developer HUD: engine font, one dark teal panel style, no icons, no portraits, no movement, no sound of its own beyond `ui`. Nothing says courier, or bright and funny. It looks least finished exactly where the game is most colourful.

Overlaps
1. Subtitle bar runs *under* the dialogue box and shows through it (07, v04, e16). Two voices on screen at once.
2. Subtitle bottom is y 766 for two lines and the weapon panel starts at 770, overlapping horizontally from x 1000 to 1180. Lines over about 135 characters make three lines and collide [calc].
3. Boss tip in the feed (up to 3 lines, x 28-648) meets the 44 px area title (x02, g19). Four texts name or explain the same boss at once: bar, area title, feed, shield hint (v14).
4. Compass diamond hangs below the compass and touches the boss name (12, x05, g20).
5. Off-screen waypoint is clamped onto the weapon panel; the distance prints over the slot text (s24, 14, g19).
6. Menus let the HUD show round the edges, cutting the objective text mid-word (every menu shot).
7. End panels sit on live feed lines and giant NPC name labels (x11).

Legibility
8. Sizes 12-15 px carry real information (slots, status, hints, shop descriptions). At 720p that is 10-12 px.
9. Locked weapon slots are dark grey on dark grey, about 1.5:1; "9 GRAV" and "0 DISC" touch (g20).
10. Text straight on the world with an outline: cream or yellow on sand and sky is weak (s05, s24); grey key hint about 1.6:1.
11. Damage numbers stack on each other ("10 10 1 700" in 12).
12. "Pip:" bold is synthetic (the engine font has no bold here) and looks smeared.

Hierarchy and space
13. The weapon panel is 570x100 (4% of the screen) and mostly words: weapon advice that never goes away. Health is a thin strip far from the eye.
14. XP is drawn twice (arc and bar); "JAX VEGA" is always there.
15. Mission title in orange outranks the actual instruction.
16. Every notification has the same weight: "Mission complete", "LEVEL UP!", "Haven Falls is down the path" are coloured lines in one list. In 08 five of them stack.
17. Journal: half the panel is empty, the other half is a grey paragraph of 50 mission names (w17). Records are empty in most shots, so their full look was not judged.
18. Map: a 620 px picture in an 1100 px panel, blurred 200 px texture, markers for one objective only; label "Gallows Mesa", "Underwriter's isle", "Collector's camp", "Scrap heap" hang off the map edge; player arrow is small and vanishes on "The Promenade" (h20); pale names on Seren's white sea.
19. Shop: 18 near-identical rows, the button bar is the darkest thing on a dark panel, rank is a number, no picture, no "what changes", scroll cuts a row in half (s29, w18). Panel grows to 780 px and sits low.
20. Dialogue: the speaker is a small caps label, and the camera shows Jax's back, so the talking character is often not visible at all (07).
21. Flight: HULL made of pipes is the weakest piece of UI in the game; the control line stays for the whole run.
22. End panel and credits: fine structure, no celebration; "Krell robots defeated" in one and "Robots defeated" in the other; Episode 10 still says THE COMPLETE SERIES although Episode 11 exists.

Missing feedback: buying, saving, equipping, level up, item get, objective ticked, hit direction, low ammo, dodge ready, tether time left, controller glyphs, hover states, current region on the map, which world a mission is on.

---

## 3. Settings, input, accessibility

### 3.1 Exists (`user://settings.cfg`, G:391-414)
| Setting | Range | Default | Key |
|---|---|---|---|
| Mouse sensitivity (also scales stick) | 0.2-3.0 step 0.05, no number shown | 1.0 | controls/mouse_sensitivity |
| Volume (Master bus only) | 0-1 | 0.8 | audio/master_volume |
| Field of view | 60-100 | 75 | video/fov |
| Invert look (used for flight Y too) | on/off | off | controls/invert_y |
| Fullscreen | on/off | off | video/fullscreen |
One save slot (`user://jax_and_pip_save.json`), automatic at each mission step and every rest.

### 3.2 Bindings (G:59-107, all built in code; none can be changed)
Keyboard: WASD/arrows, Space, Shift, Q/Ctrl, E, F/V, 1-0, wheel, J/Tab, M, Esc/P, G, H, LMB, RMB, (R unused). Keys are physical, so prompts must be translated for other layouts.
Pad: A jump/glide, B dodge, X hammer, Y interact, L3 sprint, RB/LB next/prev gun, Start pause, Back journal, D-up map, D-down or R3 tether, D-left uplink, RT fire, LT aim. **D-right is free.** Dead zone 0.25 for all.
Text never changes with the device: "[E]", "G  PULL", "H  HACK", "SPC GLIDE", "E / Space / Click". Key names are also inside story strings: "key 5/7/8/9/0", "(H)", "press G", "F hammer" in charge_node.gd, enemy.gd, boss `shield_hint`s, the "Got the ..." notices, quest text `signal_boost`, and several dialogue lines.

### 3.3 Missing
Music / effects / voice blips / ambience volumes (needs buses: only bus 0 exists); mute when unfocused; separate stick sensitivity, dead zone, vibration; aim-sensitivity; toggle for aim and sprint; key and pad remapping; quality preset, resolution scale, shadows, MSAA, VSync, frame cap, window mode with borderless; camera shake and hit-stop strength; subtitle size and background; text speed / instant text; HUD scale and opacity; colour-blind safe markers; hold-to-skip; back button (B) in menus; focus on every screen; reset to defaults; delete/second save slot; last-save time.

---

## 4. Visual identity [proposal]

### 4.1 Idea: "Everything is a parcel"
Jax works for a small, stubborn family firm. The interface is the paperwork stuck to the parcels: shipping labels, tear-off tickets, rubber stamps, tape, barcodes, route boards. Warm cream label stock and thick navy ink over a colourful world, chunky rounded corners, slight tilt on stamps, dry jokes in the small print.
- **Menus** = cream label stock, navy ink, solid colour blocks.
- **HUD** = the same shapes in navy plates with cream text, so it stays readable over sand, snow, sky and night.
- **Pip's things** (hack, scans, tips) use teal and small round "lens" shapes. **The Board** (bosses) uses its own stiff form: red header, square corners, "FINAL NOTICE".
- Keep it original: no brown-and-gold, purple-and-orange or yellow-and-red pairing as the main brand (those are real carriers), no arrows hidden in lettering, no real barcodes or service names.
- Mark (SVG, 24 grid): a rounded parcel seen flat with one tape stripe, two small bat-wing tips on the sides (Pip's wings) and a round eye where the label seal goes. Works as app icon, loading spinner (wings flap) and stamp centre.
- Company name: see open point O1. This brief uses VEGA COURIER CO. (Haven depot, NPC title, credits).

### 4.2 Colour
| Token | Hex | Use | Checked contrast |
|---|---|---|---|
| `INK` | #14213D | text on light, HUD plates (alpha 0.88), outlines | 14.9 on PAPER |
| `INK_2` | #22345A | raised rows on HUD, hover on dark | |
| `INK_3` | #3A5080 | empty bar track, dividers on dark | |
| `PAPER` | #FFF6E3 | label stock, text on dark | 14.9 on INK |
| `PAPER_2` | #F1E3C6 | rows, wells, disabled | INK 12.6 |
| `KRAFT` | #D9A566 | cardboard backs, tape, map frame | INK 7.2 |
| `MUTED` | #5A6785 | secondary text on PAPER | 5.3 (4.5 on PAPER_2) |
| `MUTED_L` | #B9C4DB | secondary text on INK | 9.1 |
| `COURIER` (red) | #C93223 | primary buttons, stamps, tape (Jax's jacket) | PAPER text 4.9 |
| `ORANGE` | #FF8A2B | tracked objective, main missions | INK text 6.8; on INK 6.8 |
| `YELLOW` | #FFC93C | credits, crit, level up | INK 10.4 |
| `TEAL` | #17B8B0 | Pip, side missions, tether, links; `TEAL_D` #0B6E72 for text on paper (5.6) | INK 6.5 |
| `GREEN` | #36C26B | health, delivered, buyable; `GREEN_D` #1B7A43 as text (5.0) | INK 6.9 |
| `DANGER` | #E5484D fill only, text `RED_D` #A82519 (6.6 on PAPER) | damage, enemy bars, low health | never red text on INK |
| `PINK` | #FF6FA5 | bounties | INK 6.1 |
Rules: colour blocks carry **INK** text and icons except on COURIER (PAPER). Weapon colours stay `Gear.INFO[id].color` but only as fills under INK icons (5.4 to 13.1); as text on paper they fail (1.1 to 2.8).
World accents (INK on all is 5.1+): VRD #4FC36B, HAL #B98AE0, TSL #8CCBF2, SOL #F0B24A, EMB #FF7A45, ORL #3CC9C4, KLD #D98E4A, MRD #8F85E8, SRN #7FDCA8, HVN #F2C14E, VSP #8FA6D9. Used for the stripe on area titles, map frame, route board, end panel.
Never colour alone: main = square marker, side = circle, bounty = star; health under 30% also shakes and shows a cracked heart; buyable = tick, too dear = coin with a bar.

### 4.3 Type (all SIL Open Font License; ship each `OFL.txt` in `assets/fonts/`)
Already downloaded to `scratchpad/dlvis/gfonts/ofl/`. I rendered and compared them.
| Role | Font / file | Why |
|---|---|---|
| **Display**: logo, area titles, stamps, big numbers, screen titles | **Lilita One** `LilitaOne-Regular.ttf` | Fat, friendly, slightly cut-out look; one weight. Runner-up Fredoka 700 (rounder, softer). Reserved name "Lilita": do not rename or subset the file |
| **Label**: buttons, headings, HUD labels, objectives | **Barlow Semi Condensed** SemiBold, Bold, ExtraBold | Road-sign and shipping-label feel; narrow, so long objectives fit |
| **Body**: dialogue, summaries, datapads, settings | **Atkinson Hyperlegible Next** variable, wght 450 / 700, plus the Italic file | Made for legibility at small sizes. Its zero is slashed: do not use it for counters |
| **Code**: waybill numbers, timers, counters | **Chivo Mono** variable, wght 600 | The only one of the four with equal digit widths (checked), so counters do not wobble |
Text is ASCII except one "n with tilde" in kaldra.gd:1209; all four cover it.
Sizes (base canvas): Display 72 / 44 / 32; heading 26; label 22 / 18; body 24 dialogue, 20 default; code 18; **nothing below 16**. Line height 1.3 body, 1.0 display. Letter spacing +2 on ALL-CAPS labels at 18 and under.
No text outline on plates. World-space text and damage numbers: INK outline 8 on display, 6 on label.

### 4.4 Shape, spacing, lines
- Unit 4. Spacing 4, 8, 12, 16, 24, 32, 48, 64. Screen margin 32. Panel padding 24 (large 32). Gap between cards 12.
- Corner radius: chips 8, buttons 14, panels 20, HUD plates 16. Stroke: 3 on panels and buttons, 2 on chips.
- Depth: hard shadow only, (0,5) INK at 35%, blur 0-1. Pressing a button moves it down 3 and shrinks the shadow to 2.
- Label anatomy (large panels): colour header strip 56 high with icon + title; route code right-aligned; dotted tear line under the header; barcode 96x20 bottom-right; small print bottom-left.
- Two round 10 px notches at the ends of a tear line. Tape strip: KRAFT at 90%, rotated -4 to +4 degrees, only on cards that arrive (mission, item).
- Halftone dots, INK at 5%, only on the backs of full-screen menus.
- Buttons 52 high (min width 160), list rows 48, touch target gap 8. Focus = 4 px ORANGE ring 3 px outside + 1.03 scale; hover = same fill lighter; both plus `ui_move` sound.

### 4.5 Routing codes and the episode table (needed by journal, map, U12)
`WAYBILL = "%s-%02d-%03d" % [code, episode, index]`, index = position of the mission in the table below. Service class: main = PRIORITY (orange square), side = STANDARD (teal circle), id in {bounty, frostjaw, slagjaw, hesk, grinder, collector, underwriter, bailiff, quartermaster} = BOUNTY (pink star).
`quests.gd` is *not* in episode order (Episode 1-6 side jobs are at the end), so use this explicit table, 68 missions:
| Ep | Code | `Game.location` | Main | Side | Datapad prefix |
|---|---|---|---|---|---|
| 1 | VRD | verdance | touchdown, signed_for, off_the_map, observatory, liftoff | glowfruit, bounty, datapads | pad_ship, pad_river, pad_gully, pad_camp, pad_ruins |
| 2 | HAL | halcyon | port_of_call, hostile_takeover, the_archive | gauntlet, lost_mail | pad_h_ |
| 3 | TSL | tessaly | cold_landing, white_out, deep_cut, cold_heart | weather_eyes, frostjaw | pad_t_ |
| 4 | SOL | solenne | far_side, dead_air, sunspire, hostile_director | dry_spell, express | pad_s_ (not pad_ship) |
| 5 | EMB | embrys | lane_seven, cold_feet, refinery_run, heart_of_forge | glass_act, slagjaw | pad_e_ |
| 6 | ORL | oriel | deep_water, light_work, siege_lines, ascendant | pearl_diver, hesk | pad_o_ |
| 7 | KLD | kaldra | foundry_fall, heavy_lifting, board_meeting, great_forge | spare_parts, grinder | pad_k_ |
| 8 | MRD | meridian | off_the_edge, the_long_road, toll_road, the_lantern | wayfinding, collector | pad_m_ |
| 9 | SRN | seren | the_garden, bloom_spires, hostile_acquisition, the_heartseed | seedkeeping, underwriter | pad_g_ |
| 10 | HVN | haven | homecoming, signal_boost, repossession, final_notice | lost_parcels, bailiff | pad_hv_ |
| 11 | VSP | vesper | return_to_sender, stormwatch, lightning_rods, boarding_party, eye_of_the_storm | stray_sondes, quartermaster | pad_vs_ |
Exceptions: `return_to_sender` and the last stage of most finales take place at the previous world's Tuppence; treat a mission as "on this world" if its episode matches **or** its current stage marker is `ship_hatch`. Two missions are both titled "Return to Sender" (`lost_mail`, `return_to_sender`): the code tells them apart. 45 datapads in total.
Episode names from the levels: 1 Verdance, 2 The Archive, 3 Beneath the Ice, 4 Beyond the Veil, 5 The Forge, 6 The Waiting, 7 The Builders, 8 The Long Road, 9 The Makers, 10 Homecoming, 11 Stormbreak. Episode 1 has no title in its script.

### 4.6 Icons (SVG)
Grid 24x24, 2 px margin, stroke 2.25 round caps and joins, one solid fill, no gradients, no `<text>`, no filters or CSS classes (Godot's SVG reader ignores or breaks on them [engine]). Draw in white so `modulate` can tint. Folder `assets/ui/icons/<id>.svg`, import scale 4 (96 px) with mipmaps.

**Weapons** (side view facing right, 32x20 area; draw from the new Blender models if they exist)
`w_blaster` stubby rounded pistol, ring at muzzle; `w_crossbow` stock with bow arc and bolt; `w_phaser` long capsule, three rings; `w_scattergun` two stacked barrels, pump; `w_arc` pistol with a zigzag between two prongs; `w_seeker` 2x2 pod with one rocket leaving; `w_frost` lance with six-point snowflake; `w_prism` barrel holding a triangle; `w_grav` open claw round a dot with two orbit arcs; `w_disc` ring blade with three notches; `w_hammer` spanner head with impact lines.
**Gadgets** `g_tether` ring with line and hook; `g_uplink` Pip's eye with two signal arcs; `g_glider` bat wing pair; `g_dash` boot with two speed lines.
**Upgrades and goods** `armor` jacket with plate; `quiver` tube with three bolts; `refill` three bolts tied; `medkit` box with heart; `rank_on` / `rank_off` stamp dots.
**Currency and status** `credit` coin with a parcel notch (not a dollar or C sign); `xp` four-point star; `heart`, `heart_cracked`; `shield`; `heat` flame; `energy` bolt; `chill` flake; `overheat` flame in triangle; `lock`; `check`; `cross`; `save` (parcel dropping into a slot); `clock`; `skull_bot` (dented robot head, friendly).
**Missions** `m_main` rounded square with arrow; `m_side` circle with parcel; `m_bounty` star; `m_done` stamp ring with tick; `m_new`; `m_offworld` planet with dashed route.
**Map** `p_you` (rounded arrowhead), `p_objective`, `p_place` dot, `p_ship` Tuppence top view, `p_shop` crate with tag, `p_talk` speech bubble "!", `p_turnin` bubble "?", `p_boss` notice sheet, `p_updraft` three curls, `p_anchor` ring, `p_checkpoint` flag, `p_record` datapad (found ones only).
**HUD world tags** `t_hack`, `t_jam`, `t_tether`, `t_pull`, `t_blocked`, `t_offscreen` (chevron rotated by code).
**Input** keycap blanks `k_1` (24 wide), `k_2` (36), `k_wide` (56) with the letter drawn as text over them; `mouse_l`, `mouse_r`, `mouse_m`, `mouse_wheel`, `mouse_move`; pad `pad_a b x y` as circles (position dots on the ring so they read without colour), `lb rb lt rt`, `l3 r3`, `stick_l stick_r`, `dpad_u d l r`, `start`, `back`. Draw your own generic shapes.
**Menu** `resume, journal, map, settings, save, quit, audio, video, controls, access, back, track, buy, play, new, close`.

Three templates to copy:
```
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><path fill="#fff" d="M12 21C5 16 2 12.6 2 8.6 2 5.4 4.4 3 7.4 3 9.3 3 11 4 12 5.6 13 4 14.7 3 16.6 3 19.6 3 22 5.4 22 8.6 22 12.6 19 16 12 21z"/></svg>  heart
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><path fill="#fff" fill-rule="evenodd" d="M12 2a10 10 0 100 20 10 10 0 000-20zM8 8h8v8H8zM11 8h2v3.5h-2z"/></svg>  credit
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><path fill="none" stroke="#fff" stroke-width="2.25" stroke-linecap="round" stroke-linejoin="round" d="M4 12.5l5 5L20 6.5"/></svg>  check
```

### 4.7 Portraits
Render from the character models in Blender: 512x512 transparent PNG, head and shoulders, three-quarter turned to the right, same soft key light plus world-coloured rim; mirrored in code for the other side. Expressions: Jax 5 (grin, deadpan, alarmed, proud, wince), Pip 4 by eyelid (open, half, wide, happy arc); everyone else 1, main cast 2.
Path `assets/ui/portraits/<id>.png`, id = speaker lowercased, spaces to underscores. Missing file = fallback stamp: round badge in a colour picked from the name's hash, first letter in Display. That covers crowd speakers, whose names are variables (`_talk([[nm, line]])` in all 11 levels), so nothing can fail.
Speakers by number of lines (regex count, approximate): Jax 161, Ilsa 92, Korr 91, Pip 78, Crane 20, Rina 20, Sefa 19, Vance 18, Hollis 16, Rook 15, Juno 15, Oona 13, then 5-9 each: Lio, Otto, Neeko, Dex, Brekke, Oduya, Aster, Wren, Vexa, The Receiver, Bex, Kasimir, Marisol, Kito, Bo, The Choir, Saar, Tamsin, Matteo, Pell, Bramble, THE TITAN, Vex, Tove, Quill; 4 or fewer: Dez, Mags, Zara, THE CRADLE, Harl. Do the first 12 first.
**Name traps:** "Rook" is a harbourmaster (Halcyon) and a disc-wright (Meridian); "Sefa" is an archivist (Halcyon) and an elder (Meridian); "Wren" is on Solenne and Vesper; "Juno" is a bartender (Halcyon) and a marshal (Kaldra). Look up `<id>_<location>` first, then `<id>`.

---

## 5. Motion and sound rules [proposal]
- Tokens: `FAST` 0.10, `BASE` 0.18, `SLOW` 0.28 s. In = `TRANS_BACK, EASE_OUT` (overshoot about 6%) for cards and stamps, `TRANS_CUBIC, EASE_OUT` for plates. Out = `TRANS_CUBIC, EASE_IN`, 0.7x the in time, no overshoot. Input works from the first frame; nothing waits for an animation.
- **Arrive from where they live:** health from the left edge 40 px, weapon from the right, mission slip from the right, boss notice from the top, dialogue from below, menus rise 32 px with -1.5 to 0 degrees settle. Lists stagger 0.03 s per row, at most 6 rows. Fade alone is only for full-screen black.
- **Leave:** same edge, faster. Dialogue start slides stats, weapon, compass out (0.12) instead of the current pop; they return 0.18 s after control comes back.
- **Bars:** loss: front edge snaps in 0.05 s, a pale trailing block (`PAPER` on player, `YELLOW` on enemies and bosses) holds 0.35 s and then drains at max(0.6 of the bar per second, gap / 0.4 s); another hit restarts the hold. Gain: front eases in 0.25 s with a bright tip. Heat, charge, reload: no trail, direct. Boss at a phase tick: that segment cracks and falls 20 px. Health under 30%: heart beats at 1.2 Hz, bar shakes 2 px on hits only.
- **Numbers** (credits, XP) roll to the new value in 0.4 s (Code font); the counter pops 1.0 -> 1.15 -> 1.0.
- **Mission updates:** objective done: tick draws 0.2 s, line is struck through, slides right 0.18 s; new one prints in from the left 0.25 s with a "printer" tick sound; slip stays large 4 s, then settles to compact. Count step (n/m): only the counter pops, small ring fill.
- **Mission complete:** slip slides to top centre, stamp "DELIVERED" lands: scale 1.8 -> 1.0 in 0.12 s, rotation -8 degrees, INK flash 1 frame, thump, dust ring; rewards roll up 0.5 s; holds 1.8 s; tears along the dotted line and drops. Queue the next card 0.25 s later. Never blocks play.
- **Boss tips** and other long notices are "Pip notes" (teal, lens icon), one at a time, time = 2.5 s + 0.05 per character (max 9 s).
- Reduced motion setting: replaces slides and pops with 0.12 s fades, no shake.
- Use unscaled time (`Tween.set_ignore_time_scale(true)` [engine, check it exists in 4.5]) so a hit-stop does not freeze the HUD.
- Sounds asked from the audio work, on a `UI` bus: `ui_move, ui_ok, ui_back, ui_open, ui_close, ui_deny, ui_buy, ui_equip, ui_stamp, ui_print, ui_tick, ui_tear, ui_toast, ui_type_<voice>`. Until they exist use `Sfx.play` ids already used: `ui, coin, objective, quest, complete, levelup, pickup, talk`. `Sfx.play` adds +/-5% random pitch and does nothing for unknown ids.

---

## 6. Screens, wireframe level (1600 x 900) [proposal]

### 6.1 HUD
```
+--------------------------------------------------------------------------------------+
|[Jax] =====health=====   |        W . nw . N . ne . E  (compass, no box)     | #MAIN  VRD |
|(LV)  ==xp==  (o) 1,250  |  [FINAL NOTICE  THE RECEIVER ====|=====|==== ]    | Hack the   |
|                         |  [shield === hint with icon]                      | towers 1/3 |
| Pip note / toasts       |          AREA TITLE (y 190)                       +------------+
|                         |                                                                |
|                         |                    +   crosshair                               |
|                         |              [E] Talk to Dez                                   |
|                         |                                                                |
|  gadget chips           |   (o) Pip: subtitle line, max 2 rows     [ icon  weapon ]      |
|  (G) (H) (Q) (glide)    |                                          [ bar / ammo   ]      |
+--------------------------------------------------------------------------------------+
```
| Part | Rect | Detail |
|---|---|---|
| Health block | (32,28) 372x84 | Jax portrait badge 72 round, expression changes: grin, wince on hurt (0.4 s), worried under 30%. Bar (112,36) 268x24 radius 12, number inside right in Code 18. XP thin 268x6 below, level number in a small stamp at the portrait's lower right. No name text |
| Credits | (112,82) | coin + Code 20. Hidden 4 s after the last change unless near a shop NPC or in a menu |
| Compass | centre, y 24, 480 wide | letters and ticks only, INK outline, fading at both ends; diamonds for every active mission on this world (tracked large, others 60%); distance under the tracked one |
| Boss | centre, y 70, 680x44 | square Board form: red strip "FINAL NOTICE" with name (Label 22), 16 px bar with ticks at phase points (needs optional `phase_marks: Array[float]` on bosses, default 2/3 and 1/3; the feel notes give Excavator 1/2, Korr 0.6 and 0.3, Warden and Juggernaut 0.4), shield bar 8 over it in cyan with a shield icon; hint chip below with weapon or key glyph, shakes on a blocked hit. When a boss is active, the area title for the same name is skipped |
| Mission slip | right 32, y 28, 380 wide | header strip 28 in class colour: icon, waybill code, small "J". Objective in Label 22 PAPER on INK plate, up to 3 lines; counter as filled dots when m <= 5 else n/m. Title only for 4 s after a change. Off-world: `m_offworld` + "Fly to Seren". Compact after 6 s of no change (objective only) |
| Toasts | (32,132) 420 wide, max 3 | rounded chip: icon + Label 18; hold 3.5 s. Categories in 7.4 |
| Area title | centre, y 190 | Display 44 on an INK torn strip with a world-colour edge, second line Label 20, code at the right end. 0.25 in, 2.2 hold, 0.2 out |
| Interaction prompt | centre x, y 540 | glyph 36 + Label 22 in a pill; pops 0.12 s; pressed state on use |
| Subtitle | centre, **bottom edge y 736**, 720 wide, grows up | speaker badge 48 + name chip + Body 22; max 2 rows, longer lines split into pages by time. Hidden while dialogue is active, waiting lines are kept |
| Weapon | right 32, bottom 32, 300x92 | icon 88x56 on weapon colour, name Label 18, one gauge 180x14 (heat, energy, charge, reload, disc in hand); bolts as Code 28 "8" + "/12" with pips. Tip text only for the first 10 s after getting the gun, then only in the wheel. Neighbour guns as two 28 px ghost icons for the scroll wheel |
| Gadgets | left 32, bottom 32 | 44 px round chips with glyph: tether (ring shows hang time), uplink (progress ring), hammer, dodge (cooldown sweep), glider. Dim when no target, pop when one is found |
| Waypoint | world | class icon in a 32 px pin + metres. Off screen: chevron on an ellipse of 0.80 x 0.72 of the screen, never inside the weapon, subtitle or slip rects |
| Enemy bar | world | 64x8 radius 4, INK 2 px frame, trail. Elite 110x10 with name and star. Position from `cfg.height * _model.scale.y + 0.7` (enemy notes report bars inside large elites) |
| Damage numbers | world | Display 26, crit 36 YELLOW with a burst; merge hits on one target within 0.25 s; blocked = shield icon; jam = `t_jam` |
| Crosshair | centre | per weapon: blaster cross that opens with heat; crossbow ring closing on re-cock; phaser brackets with energy arc; scattergun wide circle; arc three prongs; seeker four corner brackets + lock pips; frost small ring with chill arc; prism triangle filling; grav circle with orbit; disc ring with bounce count. Kill marker red 1.4x |
| Damage direction | ring r 150 | 60-degree arc toward the source, 0.7 s (needs the source position: new optional call `hud.on_player_hurt_from(pos)`) |
| Low health | edges | soft red corners plus heart; replace the 0.35-0.5 pulsing red flood |
| Save | bottom centre-right | parcel icon drops into a slot, 1.0 s, on each successful save (at most every 10 s) |

### 6.2 Dialogue
```
              ( portrait 220 )  +-----------------------------------------------+
                                | [DEZ  Quartermaster]              VRD  o o o   |
                                |  Well, look at that. A courier who actually   |
                                |  turned up. What have you got for me?         |
                                +---------------------------------------- [E] >--+
```
- Box 1000 wide, 168 to 230 high, **bottom fixed at y 860**, grows upward, cream label. Portrait 240 px stands on its top left edge, overlapping by 24; Jax and Pip stand on the right, mirrored, box tail follows. The previous speaker stays, 85% size, 50% dark.
- Name tab: colour block, Label 22; title from the level's `npcs[id].title` in 16.
- Body 24, max 3 rows (about 78 characters per row, so 275 characters need 4: allow 4 at 22). Reveal 45 characters per second with small stops at `. , ? !`; voice blip every 3rd letter, pitch per speaker. Test note: `_show_current()` must not depend on the reveal.
- Leading bracket, `^\(([^)]*)\)\s*`: show as a small italic MUTED line above the text. "over comms / radio / speakers / Krell band" adds a radio frame to the portrait and a filter flag for sound.
- Next: glyph + bouncing chevron; press finishes the text, then advances. Hold 0.5 s = fast forward. Log of the last 30 lines behind the journal key [optional].
- HUD: subtitle hidden, mission slip stays compact, world name labels hidden (npc.gd: `_name_label.visible = d < 9.0 and not talking`).

### 6.3 Choices and the Route board
- 2-4 options: ticket buttons 520x48 stacked **above** the box on the right (bottom y 640, growing up), number stub at the left, focus on the first, keys 1-9 and 0.
- 5 or more options (only the Tuppence): "ROUTE BOARD" card 1040x560, `choice_box` becomes a 2-column grid of the same Button children: world disc, name, code, mission badges if something is active there, "HOME", "STAY". Parse the world from the label text ("Fly to X", "Launch for X", "Set course for ..."); unknown text shows as a plain ticket. No level edits needed.

### 6.4 Journal ("Dispatch book")
Panel 1320x780. Header: title, tabs `Active | Delivered | Records | Jax`, LB/RB or Q/E to switch, J/Esc/B closes.
- **Active**: left list 420 (main first, then this world, then others by code); each row: class icon, title, code, small progress. Right: a full waybill: title Display 32, FROM world / FOR person line, summary Body 20, stages as a checklist (done ones ticked and struck, current with counter, future ones hidden as "- - -"), reward coins and XP, buttons `Track` (primary) and `Show on map`.
- **Delivered**: grid by episode, 11 rows with world stripe, each finished mission a small stamped slip; "18 / 23 side jobs", "45 main".
- **Records**: the found pads by world, unread dot, empty slots as outlines, count n/45; text page on the right.
- **Jax**: level, XP, robots, time, credits, gun ranks as stamp dots.

### 6.5 Map
Full-screen: map 780x780 left of centre on a KRAFT frame, legend and mission list 360 on the right. Texture 384 px with filtering, plus contour lines from the height function if cheap. Names in Label 18 with INK outline, 4-way placement so they stay inside the frame and avoid each other. Layers: places, Tuppence, shops, every active mission here, people with "!" or "?" (`npcs[*].marker_check`), checkpoint. You = 28 px ORANGE arrow with white rim and a slow pulse. Wheel or triggers zoom 1-3x, drag or stick pans, click a mission to track it. Title strip from `map_info().title`, world code, "N" mark. Off-world tracked mission: a ticket "Next stop: SEREN".

### 6.6 Shop
Panel 1320x780. Header in the vendor's colour with `shop_title`, credits at the right (Code 28, rolls when spending). Left: tabs `Guns | Gadgets | Jacket | Supplies`, 3-column cards 250x150: icon on weapon colour, short name, rank dots, price tag; states buyable, too dear (price in RED_D with a bar), maxed (stamp MAX), full. Right 380: big icon or turntable, effect as **now -> next** (`Game.weapon_damage` values, reach, seconds), description, `Buy` (primary). Supplies row pinned at the bottom: medkit and bolts, one press each. Buying: tag tears off, dot stamps in, credits roll, vendor bark in a bubble; no rebuild. First focus = cheapest affordable. "Owned gun not found yet" cards stay hidden as now.
Split names at ": " (all upgrade names use "Weapon: Part"; "Courier Jacket Plating", "Bigger Quiver", "Bolt Bundle", "Field Medkit" have none).

### 6.7 Weapon wheel (new)
Hold **middle mouse or C**, or **D-pad right** (all free), 0.12 s delay. Ten slots, r 230, icon on colour, locked ones as dotted outlines with "?"; centre shows name, one-line tip, gauge and rank dots. Mouse direction or right stick picks; release equips via `player.equip(id)`; tap = previous gun. Time slowed to 0.25 through the shared time-scale owner, never paused. Look input must be ignored while open: needs a flag in player.gd (`_unhandled_input` motion and `_gamepad_look`); do **not** use `controls_enabled`, the level overwrites it every frame. 1-0, wheel and LB/RB keep working.

### 6.8 Title
Tuppence in the right 55%. Logo in two lines, Display 112/96, "COSMIC" INK on a cream label, "COURIER" PAPER on a COURIER-red strip, tilted -3 degrees, stamp seal overlapping. Under it a waybill: `NEXT STOP  VSP-11  VESPER, level 28, 5h 12m, saved 2 days ago` (needs a peek function that reads the save without loading it, and a saved time stamp, optional key so old saves still load). Buttons 400x60: Continue, New delivery, Settings, Credits, Quit. Bottom: glyph hints for navigation only (controls move to Settings and to in-game first-use prompts). Version number bottom right. New game over an old save: hold to confirm on a ticket marked VOID.

### 6.9 Pause and settings
- **Pause**: left column 420 cream strip over the dimmed game (INK 55% + halftone, HUD hidden): PAUSED, current mission slip, Resume, Journal, Map, Settings, Save (turns to "Saved" with a tick for 1.5 s), Save and quit. Right: Jax and Pip as paper cut-outs doing something idle [optional].
- **Settings**: panel 1100x760, tabs Controls, Sound, Picture, Comfort, Bindings; rows 52 with the value written out; sliders move by keys 5%, pad left/right; every change applies at once and is saved on leaving; `Reset tab`. List in 3.3. Bindings: two columns (keyboard, pad), press-to-bind with conflict warning, Esc cancels.

### 6.10 Mission complete, item, level, episode end, credits
- **Mission complete**: 5, non-blocking card 520x150, top centre y 150; under the boss bar if one is active.
- **New gun / gadget**: card 620x180 bottom centre: icon big, name Display 32, one line, the glyph to use it; 3.5 s or until first use.
- **Level up**: portrait badge spins, "LEVEL 12  +15 health  +6% damage" strip 1.6 s; queue after the mission card.
- **Episode end (big card, 900x620)**: proof of delivery. Header in world colour `EPISODE 11  STORMBREAK`, summary line, table: missions, side jobs (this episode and total), robots, records, time, credits; signature of the person who received it; stamp lands last; buttons `Keep exploring`, `Title screen`. One shared builder for Haven and Vesper.
- **Episodes 1-9**: a non-modal "delivery slip" 520x220 in the flight scene during the jump and arrival (about 12 s of free screen), nothing to press, so flight timing and tests do not change.
- **Credits**: a long receipt printing upward on a cream strip 760 wide, Episode rows with world stripe and stamp, 34 s as now; hold E / A / click 0.6 s to skip with a ring; keep `_credits_skip` working. Add Episode 11 and drop "THE COMPLETE SERIES" (O2).

### 6.11 Flight HUD
Hull: Tuppence outline icon with 10 rounded segments (32,28) and a spare-shield pip that breaks when used (`shield_resets`). Route line along the top: departure disc, arrival disc, small Tuppence at `dist / 2940`, ticks at waves (260, 820, 1380, 1900) and gunship (2150). Tally top right: raiders down n, turrets 3 dots. Reticle: two nested brackets (near and far) that turn ORANGE inside the aim-help radius. Tags: corner brackets scaled by distance, arrow at the edge if off screen, incoming-bolt warning arc. Gunship uses the Board notice bar with 3 segments (turret hp 6 each). Boost: speed lines and a chevron. Speech uses the same subtitle plate with badge. Controls hint: glyph row, first 8 s of a player's first flight only. Real pause (`GameMenus` with pause and settings only).
Keep `info`, `crosshair`, `center_label`, `fade` as members; keep `_say`.

---

## 7. Implementation plan

### 7.1 New files
```
assets/fonts/ (4 families + OFL.txt each)     assets/ui/icons/*.svg   assets/ui/portraits/*.png
scripts/ui/ui_kit.gd        class_name UIKit      colours, sizes, fonts, theme(), styleboxes, icon(id), portrait(name)
scripts/ui/input_glyphs.gd  class_name Glyphs     last device, glyph for an action, text filter
scripts/ui/ghost_bar.gd     class_name GhostBar   bar with trail, ticks, icon
scripts/ui/label_panel.gd   class_name LabelPanel cream card: header strip, code, tear line, barcode
scripts/ui/toast_layer.gd   class_name ToastLayer layer 60, ALWAYS, group "toasts"
scripts/ui/card_queue.gd    class_name CardQueue  mission, item, level cards one at a time
scripts/ui/end_card.gd      class_name EndCard    shared episode end builder
scripts/ui/weapon_wheel.gd  class_name WeaponWheel
scripts/episodes.gd         class_name Episodes   table 4.5
```
`hud.gd`, `menus.gd`, `dialogue_ui.gd`, `menu.gd` keep path, class name and public API. Run the editor import once after adding fonts, SVGs and class names, or `load()` and `class_name` lookups fail in tests and export. `export_presets` uses `all_resources`, so assets are packed.

### 7.2 UIKit
- Build one `Theme` in code (static, cached): default font and size, `Button` (normal, hover, pressed, focus, disabled), `Label`, `RichTextLabel` (normal, bold, italics fonts), `PanelContainer`, `HSlider`, `CheckButton`, `ScrollContainer`, `TabBar`, plus type variations `HudPlate`, `Ticket`, `Primary`, `Danger`, `Code`, `Title`.
- A Theme does not pass through a CanvasLayer [engine]: set `root.theme = UIKit.theme()` on the top Control of every layer. Do not rely on `ThemeDB.fallback_font`; hud.gd:34 and menus.gd:343 use it now.
```
static func panel(bg: Color, radius := 20, pad := 24) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_border_width_all(3)
	s.border_color = INK
	s.set_content_margin_all(pad)
	s.shadow_color = Color(INK, 0.35)
	s.shadow_size = 1            # 0 draws no shadow
	s.shadow_offset = Vector2(0, 5)
	return s
static func weight(path: String, w: int) -> Font:
	var f := FontVariation.new()
	f.base_font = load(path)
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
	return f
```
- Set `Build.label` to use the Label font as well, so world signs match.

### 7.3 HUD structure
```
HUD (CanvasLayer 5)
  vignette      Control, IGNORE       (index 0)
  canvas        Control, IGNORE       world-anchored and centre drawing: waypoint, bars, numbers, targets, crosshair
  plates        Control, IGNORE, theme  stats, weapon, gadgets, slip, boss, compass, area, prompt, subtitle, cards
  fade          ColorRect             last child
```
- Keep `canvas.draw.connect(_draw_hud)` for the world-anchored parts (many small moving things; drawing is the right tool). Move fixed plates to Controls and update them only when a value changes: cache last values and compare in `_process` (tests and levels write `Game.health`, `Game.credits` directly, so signals alone would miss changes).
- `_live := player and player.controls_enabled` drives slide in/out of `plates` through a tween on `modulate` and offsets; **never set `visible = true` on direct HUD children after `_ready`** (launch hide, 0.2).
- Members to keep: `player, canvas, font, objective_title, objective_text, prompt_label, subtitle_panel, subtitle_label, notify_box, vignette, fade, area_label, timer_text, timer_color`. Only `canvas, fade, timer_*, player` are read outside; the rest may become the new nodes.
- `fade_to`: keep returning a fresh `create_tween()` with one property step. Do not kill an older one: a level may be awaiting it. The start-up fade in `_ready` (1.2 s) already overlaps the levels' own fade-in; let the last writer win by checking a counter in a `tween_method`, not by `kill()`.
- `damage_number(pos, amount, crit, kind := "")`: see U10. `call_group` with three arguments still works.
- GhostBar core:
```
func set_value(v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	if v < value - 0.0005:
		_hold = 0.35
	value = v
	_ghost = maxf(_ghost, value)
	set_process(true)
func _process(d: float) -> void:
	if _hold > 0.0:
		_hold -= d
	else:
		_ghost = move_toward(_ghost, value, maxf(0.6, (_ghost - value) / 0.4) * d)
	queue_redraw()
	if _ghost <= value and _hold <= 0.0:
		set_process(false)
```
Reset `_ghost = value` on respawn (`Game.health` jumps to max) and when the boss node changes.

### 7.4 Sorting `Game.notify` without editing 106 call sites
`show_notification(text, color)` picks a presentation from the text:
| Starts with / matches | Goes to |
|---|---|
| `New mission: ` | slip flips to the new mission + `m_new` chip. G:203 and jungle.gd:711 emit it; other intros only emit `quest_updated`. Drop repeats of the same title within 5 s |
| `Mission complete: ` (title, then rewards after three spaces) | DELIVERED card. Better: new signal `quest_completed(id, reward)` emitted next to the notify in G:257, then ignore the text |
| `LEVEL UP!` | level card (use signal `level_up`) |
| `Got the `, `Pip got the ` | item card; text after `  -  ` is the tip; id by matching `Gear.INFO[*].name`, else "Lumen Tether", "Gust Glider", "Uplink", "override key" |
| contains ` upgraded: ` | upgrade chip with rank dots |
| `Record found: `, `Datapad: ` | record chip; Verdance prints the whole record (jungle.gd:1088), show only the title |
| ends in `(n / m)` | counter chip; hide it if the slip counter for the tracked mission just changed |
| `Game saved`, `Health restored`, `Could not save`, `Save failed` | save icon / red toast |
| over 60 characters, or contains `  |  ` | Pip note (control hints: swap key names for glyphs) |
| else | plain chip; keep the passed colour only as the icon tint |

### 7.5 Glyphs
- Autoload or a child of `Game`, `_input` watches the last device (ignore stick movement under 0.4 and mouse movement under 4 px), emits `device_changed`.
- `Glyphs.for_action("interact")` reads `InputMap.action_get_events`, so it follows rebinding; keyboard text through `DisplayServer.keyboard_get_label_from_physical()` [engine].
- `Glyphs.expand(text) -> String` (BBCode with inline icons) used by dialogue, subtitles, notes, objectives, boss hints. Replace known patterns: `key 0-9` and `(0-9)` after a gun name -> `weapon_n`; `key G`, `(G)`, `press G` -> `tether`; `H` -> `uplink`; `(F)`, `F hammer` -> `melee`; `(Q)` -> `dodge`; `(J to read)` -> `journal`; `left mouse`, `right mouse`, `HOLD jump`. Match whole tokens only: "(0/3)" and "(4)" inside counters must not match. Source strings stay untouched.
- Plain `Label` nodes cannot show icons; use RichTextLabel with `add_image`/`[img]` or an HBox.

### 7.6 Menus and dialogue
- GameMenus: `_open` flag for `is_open()`; keep nodes per screen, animate `root`; on close, unpause at once and let the panel leave in 0.12 s with `mouse_filter = IGNORE`. A new `open()` during that time kills the exit tween. Handle pause/journal/map/`ui_cancel` in `_input`, not `_unhandled_input`: once buttons hold focus, Tab (journal, and `ui_focus_next`) and Space would be eaten first. Guard while rebinding.
- Focus: every screen sets a first focus after build; remember the last focused id per tab.
- Hide HUD `plates` while a menu is open (group call `hud.set_menu_open(bool)`).
- Map image: build row by row over frames after the level has loaded (8 rows per frame, 384 rows), or on first open show a "printing" sweep. `map_color` reads static terrain functions and `Terrain.height_override`; I would not move it to a thread without checking.
- DialogueUI: `panel` anchored bottom, `grow_vertical = BEGIN`; `choice_box` may change class (any Container) but see contract 0.2. Add to group `"dialogue_ui"` so the HUD can hide subtitles. Fix U1.
- `replace_remaining` slices by `_index`; do not pre-split `_lines` into pages. Page inside the view.

### 7.7 Levels, flight, title
- haven.gd / vesper.gd: replace the bodies of `_show_end_panel` with `EndCard.show(self, data, close_fn, title_fn)`, keep the function names and `_credits` / `_end_panel` variables (null means closed).
- flight.gd: `_target_tag`/`_place_tag` types and the four `as Label` casts must change together; `l.size` is used to centre.
- menu.gd: `_clear()` leaves old buttons for one frame; set focus after `call_deferred`.
- project.godot: icon, and register `Glyphs`/`ToastLayer` autoloads if chosen. Audio buses need `default_bus_layout.tres` or `AudioServer.add_bus` before `Sfx` creates its players (all on Master now).

### 7.8 Order of work
| Step | What | Size | Visible gain |
|---|---|---|---|
| 1 | U1, U2, U3, U4, U6, U9, U14 on the old look | S | shop and travel usable |
| 2 | Fonts, UIKit theme, icons, LabelPanel, GhostBar | M | everything changes face |
| 3 | HUD plates, slip, boss notice, subtitle, prompts | L | every second of play |
| 4 | Notify sorting, card queue, stamps, level and item cards | M | rewards feel like rewards |
| 5 | Dialogue with portraits, route board | M | every conversation |
| 6 | Shop, journal, map | L | |
| 7 | Glyphs and expand | M | pad players |
| 8 | Title, pause, settings, buses, rebinding | L | first impression |
| 9 | Flight HUD, end cards, credits | M | |
| 10 | Weapon wheel, crosshairs, damage direction | M | with the feel pass |
Steps 3-10 touch different functions and can be split between people after step 2. hud.gd is shared with the feel pass: agree on one owner.

### 7.9 Checks to add
A `CC_TEST=ui` run that prints PASS/FAIL and saves shots:
1. After `w._talk_dez()` and picking child 0: `menus.is_open()` and `Input.mouse_mode == VISIBLE` (U1).
2. An 11-option choice: every button's `get_global_rect()` inside the viewport (U2). Repeat at 1280x720, 1600x1200, 2560x1080.
3. Walk the HUD tree: every Control has `mouse_filter == IGNORE` (0.3).
4. `await hud.fade_to(1, 0.2).finished` returns while another `fade_to` starts midway.
5. Open and close each screen twice in one frame: `is_open()` and `paused` agree.
6. Every speaker name in the levels resolves to a portrait or fallback; every `Gear.INFO` and `SHOP` id has an icon.
7. Longest strings fit: mission stage 91 chars, dialogue 275, subtitle 158, notice 171, title "Bounty: The Quartermaster", area "THE REPOSSESSION YARD".
8. Text sizes: no Label under 16.
9. Shots of title, pause, all settings tabs, choices, full journal (all 68 done), records 45/45, credits, flight.

---

## 8. Open points
- O1 **Company name.** The ship's hull says "STARLINE COURIERS" (structures.gd:41); the depot, Rina's title, the credits and the end panels say "Vega Courier Co.". Pick one before drawing the logo; this brief assumes Vega.
- O2 Episode 10's end panel and credits call the series complete while Episode 11 exists. A story decision.
- O3 Speakers sharing one name (4.7) need two portraits or a rename.
- O4 U1, U2, U4 and U7 come from reading the code, not from seeing them. Confirm U1 and U2 first; both take a minute in the running game.
- O5 Items marked [engine] (theme through CanvasLayer, SVG limits, `set_ignore_time_scale`, key label function, mouse events in captured mode, `variation_opentype` tags) are from knowledge of Godot 4, not from a run here.
- O6 Whether the Records column reads well when full is unknown: no screenshot has records in it.
- O7 Speaker line counts and stage-direction counts come from pattern matching and miss lines built from variables or random picks.
- O8 `_test.gd` was being edited by someone else while this was written; its line numbers here may have moved. Search by name.
