# Jax and Pip Adventures: game-feel audit

Scope read in full: player.gd, hero_rig.gd, humanoid.gd, gear.gd, pip.gd, all of scripts/combat, hud.gd, _test.gd, fx.gd, sfx.gd (play/play_at/synthesis), Halcyon jump-pad code, tether/updraft code, every level's `_process` and death handler.
Numbers marked "sim" were produced by re-running player.gd's own per-tick maths at 60 Hz. Numbers marked "log" are from the last regression logs in the scratchpad. Nothing was run in Godot for this report, so proposed values are starting points to be checked in play.
`P:` = scripts/player/player.gd, `E:` = scripts/combat/enemy.gd, `T:` = _test.gd.

---------------------------------------------------------------------------------------------------
## 0. Read this first: bugs that limit feel more than any tuning

| # | Fault | Evidence | Fix |
|---|---|---|---|
| B1 | **Every gun is held backwards and upside down.** The barrel points up the forearm to the shoulder and the grip sticks up. | P:135 sets `w.rotation_degrees = Vector3(-90,0,0)`. Guns are built barrel +Z, top +Y (gear.gd:3). Rx(-90) sends +Z to hand +Y, and the arm runs along hand **-Y**. shots/c07_run_aim.png and shots/h12_korr_fight.png both show it. Same line pattern in E:230, korr.gd:86, T:3860. | `Vector3(90,0,0)`: barrel goes to hand -Y (outward), top goes to world up when the arm is raised. Change all four places together. New glb guns must keep barrel +Z / top +Y and a child called `Muzzle`. |
| B1b | As a result `muzzle_position()` (P:521) is up by the elbow. After the fix it moves roughly 1.0 to 1.3 m forward, so a muzzle can end up on the far side of a wall Jax is touching. | Muzzle offsets are 0.52 to 0.64 m (gear.gd) | In `_combat`, ray from `global_position + UP*1.4` to the muzzle on mask 1; if blocked, use `hit.position - dir*0.15` as `from`. |
| B2 | **Lunge, knockback and recoil are almost cancelled the same frame they happen.** Horizontal velocity is `hv.lerp(target, rate*dt)` (P:425), so an added impulse v only travels v/rate metres. Melee lunge 5 m/s = 0.28 m standing. Hurt push 6 m/s = 0.33 to 0.43 m. Scattergun kick 2.5 = 0.14 m. Enemies the same: bolt/hammer 5 m/s at rate 8 = 0.6 m; the finisher's 8 m/s = 1.0 m (E:1040 with E:797). | P:425, P:943, P:995, P:597, E:797, E:377, E:675 | Keep impulses in a separate `_impulse: Vector3` that is added after steering and decays by friction (section 1.2). Same for enemies (section 6.2). |
| B3 | **Hits do not interrupt enemy attacks.** During stagger `_walk` skips movement, but `_state` stays "windup" and `_state_t` keeps counting (E:702, E:753-759), so the blow lands the moment stagger ends. Troopers fire their burst while staggered (E:335-340 runs before the stagger test at E:341). | E:753, E:335 | On stagger >= 0.25 s: if `_state in ["windup","charge_windup"]` set `_state="chase"`, `_attack_cd = maxf(_attack_cd, 0.6)`, `_burst = 0`. Exempt bruiser, golem and elites unless the kind is `hammer_heavy` or `tether`. |
| B4 | **12-voice pool drops new sounds.** `Sfx.play` returns silently when all 12 are busy (sfx.gd:24-33). One scattergun blast = 2 fire + up to 9 `hit` sounds = 11 voices; the kill explosion can be lost. | sfx.gd:12, :27 | 32 voices, steal the oldest non-priority voice, per-id minimum gap 0.035 s, per-id cap of 4. |
| B5 | Pressing dodge during jump-pad flight ruins the arc: P:398 allows it, P:405 sets `velocity.y = 1.5`, P:353 suspends gravity, but P:412 skips the dash movement. Jax can drop into the void. Double jump in pad flight also changes the arc (P:363). | P:353, 363, 398-416 | Block dodge and air jump while `_launch_t > 0.15`; in the last 0.15 s end the launch and let the move happen. |
| B6 | Gun and hammer are both visible in the right hand while swinging: `_draw_hammer` (P:204) never hides the gun. | P:204, P:295 | Hide `weapon_models[current_weapon]` in `_draw_hammer`, restore in `_stow_hammer`. |
| B7 | Scene timers run through the pause menu. `create_timer` defaults to `process_always = true`, menus pause the tree (menus.gd:53), so boss volleys, the melee hit (P:945) and lightning land while paused. | 30+ calls listed in section 11.3 | Pass `false` as the second argument for gameplay timers: `create_timer(t, false)`. |
| B8 | Overlapping `set_boot_glow(false)` timers: a dash then a double jump within 0.3 s turns the glow off early (P:370, 408, 1013). | | One `_boot_glow_t` float in `_timers`. |
| B9 | Pip hovers beside the crosshair and hides targets (shots/11b_combat.png, h12_korr_fight.png). He sits 1.03 m right and 0.81 m ahead of Jax (pip.gd:195-196). | | While aiming/firing or a boss is active: move him to the left, `Vector3(-1.25,0,0.35)`, height 1.95, blend 0.35 s. |
| B10 | `cheer()` (humanoid.gd:167, with a finished clip) is never called. The `flash` uniform in shaders/hero.gdshader is never set. `Game.level_up` (game.gd:8) has no listeners. All three are free wins. | grep | Sections 5, 6, 8. |
| B11 | Falling below y = -40 calls `take_damage` and `died.emit()` **every physics tick** (P:451-453). Jungle, Halcyon, Tessaly and Solenne have no `_respawning` guard, so their death handler can start many times. | jungle.gd:1093, halcyon.gd:1336, tessaly.gd:1580, solenne.gd:1594 | Latch it with `_fell := true`, clear in respawn/recover. |

---------------------------------------------------------------------------------------------------
## 1. Movement

### 1.0 Constants today (P:7-15, P:92-101)
walk 6.5, sprint 10.0, aim 4.5, swim 3.5, jump 8.0, double 7.5, gravity 22, dash 17 for 0.22 s, dash cooldown 0.65, coyote 0.12, jump buffer 0.14. Capsule r 0.38 h 1.8, floor snap 0.4, max slope 50 deg.

Measured results (sim):
| Move | Height | Air time | Distance |
|---|---|---|---|
| single jump | 1.52 m (log agrees: 1.52) | 0.75 s | walk 4.9 m, sprint 7.5 m |
| double jump at apex | 2.86 m | 1.23 s | walk 8.0 m, sprint 12.3 m |
| double + air dash at second apex | 3.25 m | 1.57 s | walk 14.5 m, sprint 18.5 m |
| ground dash | - | 14 ticks | about 4.0 m, then 17 m/s bleeding off |

### 1.1 Proposed values in one place
```
WALK 6.5  SPRINT 10.0  AIM 4.5            keep: tests and the race depend on them
ground accel 55 m/s2, decel 70 m/s2, turn-brake 95 m/s2 (move_toward, not lerp)
air accel 26 m/s2, air decel with no stick 6 m/s2
JUMP 8.4  DOUBLE 7.8
gravity: rising 24, |vy| < 1.8 -> x0.55, falling x1.4, terminal 28
jump cut: releasing early while rising -> gravity x1.9 (only for Jax's own jumps)
coyote 0.12 keep, buffer 0.14 keep
```
Sim of the proposal: held jump 1.58 m / 0.80 s, tap jump 1.06 m / 0.62 s, double 2.97 m / 1.33 s. **Every height in section 12 stays reachable. Do not lower JUMP or raise rising gravity beyond this**: the Sky Stair has only 0.22 m of margin.

### 1.2 Item by item
| Item | Now | Why weak | Change and place |
|---|---|---|---|
| Acceleration | Exponential lerp, rate 14 ground (P:419-425): 90% in 0.15 s, 99% in 0.30 s | Mushy start, then an endless creep to top speed; rate also depends on the target speed | `hv = hv.move_toward(target, a*delta)`, a = 55: walk in 0.12 s, sprint in 0.18 s. Replace P:417-425. |
| Stop | rate 18 (P:424): 90% in 0.12 s, tail 0.22 s | Feet slide through the tail | decel 70: stops from sprint in 0.14 s, dead stop. Play a 0.18 s skid (lean back 8 deg, dust, scuff sound) if speed was > 8. |
| Turn-around | Facing `lerp_angle` 12/s (P:434), velocity has no special case | 180 deg flips look like a swivel | If `hv.dot(wish) < -0.3*speed` and speed > 7: brake at 95 for up to 0.12 s, skid dust, then go. Facing rate 16 ground, 8 air, 18 aiming (keep). |
| Body lean | None from code beyond the run clip | Looks weightless | In hero_rig `_update_pose` after line 292: roll spine by `clamp(-yaw_rate*0.05, -0.16, 0.16)` and pitch by `clamp(accel_forward*0.004, -0.12, 0.12)`, both smoothed at 10/s. |
| Aim strafing | Rig only gets scalar `speed` (P:438), so backpedalling plays a forward run | Foot sliding whenever you fight | Add `model.local_move: Vector2`; in hero_rig:235-236 run `_phase` backwards when local z < -0.2 and yaw hips up to 45 deg toward travel, chest back the same amount. |
| Jump arc | Symmetric gravity 22 (P:354) | Floaty descent, no snap | Table above. **Use plain 22 when `_launch_t > 0`** or every pad falls short (P:1007 solves with GRAVITY). |
| Variable height | None | Tap = full jump | `_jump_cut_ok = true` only in P:359/364; if rising, `_jump_cut_ok` and jump not held, gravity x1.9. Clear it in take_damage and on any external impulse, or boss knock-ups and the lava escape (embrys.gd:1007, up 11) shrink. |
| Coyote / buffer | 0.12 / 0.14 (P:347, 356) | Good. Keep | - |
| Double jump | 7.5, ring, glow, `boost` sound (P:363-370) | No pose change: `_air_t` is not reset so the fall pose simply continues | Reset `model._air_t = 0`, add a 360 deg forward tuck over 0.38 s (rotate `root`, ease out), boot jets for 0.18 s, 6 dust puffs downward, FOV +2 for 0.15 s. Allow 60% redirect: `hv = hv.lerp(wish*speed, 0.6)` on the press. |
| Dash | Flat 17 m/s for 14 ticks, then slow bleed; i-frames 0.27 s (P:399-408) | No burst, no afterimage, no camera | Speed curve 24 -> 12 over 0.20 s (`lerpf(24,12,k*k)`, about 3.9 m so distance is unchanged). FOV +6 in 0.05 s, out 0.25 s. Three ghost copies at 0.04 s spacing fading over 0.18 s. Rotate root into a slide or roll. Whoosh + boot crackle. Keep i-frames 0.27 and cooldown 0.65; add a 0.12 s dodge buffer. Set exit speed to `max(speed, 10)`. |
| Landing | Only model squash if airborne > 0.3 s (hero_rig:230-234) | No sound, dust, camera or rumble at all | In P after `move_and_slide()`: detect the floor edge with the stored fall speed `vf`. Light (vf > 5): foot thud, 4 dust. Medium (> 11): dust ring, camera dip 0.08 m spring, rumble 0.25/0.1 s. Heavy (> 18): dip 0.18 m, trauma 0.25, 0.10 s move slow to 60% unless jump or dash is buffered. |
| Footsteps | None anywhere | The largest silent hole in the game | Fire on `_phase` crossing 0.0 and 0.5 in hero_rig:236. Surface by level: grass, metal, stone, sand, snow, wood. -14 dB walk, -9 dB sprint, pitch +/-8%. Small dust at sprint. |
| Slopes | Godot defaults, max 50 deg | Uphill and downhill speeds differ | `floor_constant_speed = true`, `floor_snap_length = 0.5` in `_ready`. |
| Steps | No step code. The capsule climbs only about 0.14 m (0.38*(1-cos 50)); anything higher is a wall | Catches on kerbs, pads, planters | Step-up of 0.35 m: if `is_on_wall()` and grounded and wish > 0.1, `test_move` up 0.35, forward 0.25, down 0.4; accept if the floor normal is < 50 deg. Smooth the model's y offset over 0.08 s. |
| Air control | lerp rate 5 (P:419); letting go of the stick brakes hard | Jumps lose reach on release; hard to correct | air accel 26, no-stick decel 6. Sprint jump reach goes up slightly, never down. |
| Glide | Opens at `vy < 0.5` while jump is held (P:376), accel 3.5, no-stick 0.4 | After the glider is owned **every held jump becomes a glide at the apex** | Open only after 0.12 s of holding past the apex, or at once on a fresh press. Bank model +/-22 deg from turn rate; dive: stick forward + look down adds sink 2.6 -> 5 and speed +4, refunded as 1.2 m lift on pull-up. Wind loop pitch 0.8-1.4 with speed, FOV +4, wingtip trails. Keep `glide_fall_speed()` and `glide_speed()` returns: T:3379 and 3434 print them. |
| Updraft | Accel 34 to 9 m/s (P:382), no sound | Rising is silent | Whoosh on entry, rattle loop, FOV +5, camera look-up 4 deg, rumble 0.15 weak pulse each 0.3 s. |
| Swim | y lerp 0.1 per tick (P:352), `model.grounded = true` so he walks under water (P:439), full jump out | No splash, no stroke | Only matters in Verdance (water -1.4) and Haven (0.0). Use the `glide` clip tilted 60 deg at half speed as a swim pose, splash + ring at entry (size from fall speed), wake every 0.35 s, bubbles. Keep the 8.0 exit jump. |
| Tether | Constant 30 m/s from the first tick (P:1155), exit 4 forward + 5 up (P:1152) | No pull or slingshot feel | 0.09 s wind-up (beam travels out, arm snaps), then speed 12 -> 34 over 0.18 s, FOV +8, speed lines, rising whine. At a non-hang end keep `_zip_dir * 9 + UP*6`, only after checking that rim landings do not overshoot (T:2512-2775). Hang: pendulum sway +/-6 deg on arrival. Swing the released-jump boost to 7 forward. |

---------------------------------------------------------------------------------------------------
## 2. Camera (P:210-235, 455-480)

Now: pivot at +1.65 m, shoulder +0.65 m, arm 4.4 m (2.4 aiming), FOV 75 (-15 aiming), follow lerp 14/s, no look-ahead, no vertical damping, pitch -1.25 to 0.9.

| Item | Why weak | Change |
|---|---|---|
| Follow | One rate for all axes; about 0.7 m lag at sprint, and each hop bobs the whole view | Horizontal 18/s. Vertical: 6/s while airborne within +/-1.2 m of the last floor height, 14/s once grounded, 22/s if falling faster than 14 m/s or more than 2 m off. |
| Jitter | Player moves in physics at 60 Hz, camera in `_process`; on 120/144 Hz screens Jax stutters. SpringArm3D also updates in physics | Turn on `physics/common/physics_interpolation`, call `reset_physics_interpolation()` in `respawn`, `recover_from_fall`, and level teleports. Test the top_level nodes (cam_rig, beams). If that proves risky, follow an interpolated position computed from the last two physics positions. |
| Look-ahead | None | Offset target by `hv * 0.10` (max 0.9 m), smoothed 3/s, off while aiming. |
| Collision | The arm starts 0.65 m to the side (P:225), outside the 0.38 m capsule, so beside a wall the shape cast begins inside the wall. Arm length also lerps on top (P:469) | First cast from the head to the shoulder point on mask 1 with radius 0.25 and shorten the shoulder offset to fit. Pull in instantly, ease out at 5/s. Below 1.1 m fade Jax with `transparency` 0 -> 0.7. |
| Shoulder | Fixed 0.65 | 0.55 roaming, 0.80 aiming, blend 0.18 s. Swap side on a middle-mouse / D-pad right press. |
| Aim | Linear-ish lerp 10/s, FOV -15 | Arm 2.2 m, FOV -12 for most guns, -20 crossbow and prism, 0.16 s cubic out. Aim down adds a slight 0.05 m push-in with each shot. |
| FOV as speed | None | Target add: sprint +5, dash +6, glide +4, zip +8, pad launch +8. In 0.12 s, out 0.35 s. Total capped at +10. Keep an accessibility toggle. |
| Recoil | None | Critically damped spring on a separate `_kick: Vector2` (pitch, yaw), stiffness 260, damping 26, applied to `cam_pitch_node` only. **Never write into `yaw`/`pitch`**: tests and players set those (T:268-272). Per-gun values in section 4. |
| Aim ray vs shake | `aim_point()` uses `camera.project_ray_*` (P:509), which includes h/v offsets, so shake moves the bullets | Build the aim ray from the un-shaken transform: `cam_rig` yaw, `pitch`, spring length. Shake and kick become visual only. |
| Pad look | Linear 2.8 rad/s, no curve (P:458); runs in physics; no slow-down when aiming, while mouse has 0.6 (P:243) | Radial dead zone 0.12, response `x^1.8`, 3.4 rad/s yaw and 2.2 pitch, ramp to 1.35x after 0.35 s at full tilt, x0.55 aiming. Move to `_process`. Separate pad sensitivity slider in menus.gd:193. |
| Aim assist | None for guns | Pad only: x0.55 look slow-down inside a 4 deg cone of a living enemy within 35 m, plus 25% rotation follow. Everyone: 1.5 deg bullet magnetism (bend `target` toward the enemy centre) with blaster, frost, crossbow. Off when `CC_TEST` is set or shots at fixed points move. |
| Lock-on | None | Hold/tap `lock` (R3 is tether today: P/game.gd:94; D-pad right is free; keyboard T). Blend yaw 9/s and pitch 6/s to the target, release at 45 m. |
| Boss framing | Same camera for a 1.8 m trooper and a 16 m Titan | When a "boss" node is `active` within 60 m: arm 5.6, pivot +0.35 m, FOV +4, and pitch bias up to +6 deg toward the boss centre when the stick is idle 0.6 s. Thunderhead: bias down when above it. |

### 2.1 Shake: current model
`_shake = max(_shake, amount)`, decays 2.5/s, applied as white-noise `h_offset/v_offset` of +/-0.15 m x amount each rendered frame (P:471-480). It never adds up, has no rotation or direction, ignores distance, and the blaster's 0.15 lasts 0.06 s at 2 cm, so it is invisible. flight.gd:866-869 is a second copy (decay 2.0, 0.3 m).

### 2.2 Replacement: trauma
```
var trauma := 0.0
func add_trauma(a, at := Vector3.INF):
    if at != Vector3.INF: a *= clampf(1.0 - camera.global_position.distance_to(at) / 40.0, 0.0, 1.0)
    trauma = minf(1.0, trauma + a)
in _process:
    trauma = maxf(0.0, trauma - 1.5 * delta)
    var s := trauma * trauma * Game.shake_scale
    _n += delta * 24.0
    rot  = Vector3(1.6, 1.4, 2.6) deg * s * noise(0..2, _n)     pitch, yaw, roll
    pos  = Vector3(0.10, 0.10, 0.04) m * s * noise(3..5, _n)
```
FastNoiseLite, simplex, frequency 1. Apply to the `camera` node transform, not cam_rig. Keep `shake(amount)` as a wrapper so the 20 existing outside calls compile: `func shake(a): add_trauma(a * 0.7)`.

| Event | trauma | Event | trauma |
|---|---|---|---|
| melee light hit | 0.18 | boss stomp (now 0.6-0.8) | 0.55 |
| melee finisher hit | 0.40 | boss crash (now 1.0) | 0.90 |
| Jax hurt (now 0.5) | 0.35 + amount/100, max 0.7 | elite dies | 0.35 |
| explosion within 40 m | 0.45 by distance | normal enemy dies | 0.12 |

Automatic guns use kick, not trauma. Cap the running total from gunfire at 0.25.

---------------------------------------------------------------------------------------------------
## 3. Melee (P:924-979)

Now: cooldown 0.38/0.38/0.60; combo window 0.7; damage 20/20/38; hit test 0.12 s after the press; reach 2.9 m + hit_radius, cone dot > 0.2; faces the nearest enemy in 5 m.
The clips play over 0.30 s (`SWING_TIME`, hero_rig:13). Contact key is frame 6 of 11 (swing0/1) and 7 of 13 (swing2), i.e. 0.15 s, so damage lands about 0.03 s before the hammer arrives.

| Item | Change |
|---|---|
| Input buffer | Presses in the cooldown are thrown away (P:925). Store `_melee_buffer = 0.20`; in `_timers`, when `_melee_cd <= 0 and _melee_buffer > 0` call `_melee()`. Allow dash and jump to cancel recovery after the hit frame. Tests press for one tick every 0.45 s (T:293), so they are unaffected. |
| Timing | Lengths 0.32 / 0.32 / 0.52, hit at 0.13 / 0.13 / 0.20. Change `SWING_TIME` to a per-kind array and drive the hit from the same clock (`_swing_t` in `_timers`), not `create_timer` (P:945). Anticipation 30%, strike 15%, recovery 55%: remap `k` with a curve that holds the first pose, then snaps. |
| Lunge | 5 m/s that travels 0.28 m. Instead solve for distance: `gap = dist - hit_radius - 1.3`, `lunge = clampf(gap, 0.3, 2.6)` (4.0 on the finisher), reach it in 0.10 s with ease-out via `_impulse`. Whiff lunge 0.6 m. Stop at ledges (Terrain.height_at drop > 2.5 m). |
| Target choice | `_nearest_enemy(5.0)` ignores where the player looks, and only the "enemy" group. Score `dist + angle_to_stick/25deg`, 6 m, 100 deg cone round the stick (or camera if idle). Include "damageable" things with a `broken`/`lit` false flag. |
| Hit-stop | Light 0.045 s, finisher 0.09 s, kill +0.04, boss 0.05 (section 9). |
| Knockback | Push along **swing direction** for swing 0/1 (right-to-left, left-to-right) mixed 40/60 with away-from-Jax: 6 m/s light, 11 m/s finisher, through the friction model in 6.2. |
| Launcher | The finisher already sets 9 up (E:1040), giving about 0.8 s air. Let Jax follow: jump pressed within 0.25 s of a finisher hit gives 9.5 up. Airborne light hits hold the enemy: `velocity.y = 2.5` per hit, max 4. Air finisher spikes down at 18 with a ground ring. |
| Plunge | Melee in the air with vy < 0 and > 2.5 m over ground: drop at 26 m/s, on landing 3.2 m radius, damage 38, trauma 0.45. New move; optional. |
| Trail | None. Ribbon mesh from two markers on the hammer (0.45 and 0.80 m up), 10 samples, 0.12 s fade, additive orange, brighter on swing 2. |
| Sparks | One flash 1.4 m ahead of Jax (P:977), not on the enemy. Spawn at the enemy's surface: `closest = e_centre - dir*hit_radius`; 14 streak sparks along the swing, one 4-point star flash 0.08 s, a 0.05 s white core. |
| Whiff | Plays the same swing sound whether it hits or not; ok. Add nothing else, but hitting a wall (ray 2.2 m, mask 1) should clang, spark, trauma 0.12 and bounce the clip back. |
| Camera | Kick (pitch, yaw deg): swing0 (0.6,-0.9), swing1 (0.4,0.9), finisher (-1.8,0) + FOV -3 for 0.05 s then back in 0.2 s. |
| Sound | `hammer` + `clang` for everything. Layer: whoosh (pitch 0.9/1.0/0.75), body thunk 60-90 Hz, material top (metal, stone, flesh, shield, crystal), and on finisher a low boom -4 dB. |

---------------------------------------------------------------------------------------------------
## 4. Shooting

### 4.0 Why the ten guns feel the same
- Base DPS sits in one band: blaster 67, crossbow 64 (74 with crits), phaser 34, scattergun 84, arc 43 per target, seeker 58, frost 40, prism 58, grav about 40 per well, disc 26 per target per throw.
- Four guns share the `blaster` sample (blaster 1.0, scattergun 0.55, frost 1.9, prism 0.5-0.35), three share `phaser` (phaser, arc, grav), three share `crossbow` (crossbow, seeker, disc). Enemies use `blaster` too.
- Every muzzle flash is `FX.flash`: a plain growing sphere, 0.12 to 0.4 m.
- No gun moves in the hand, the aim clip is one frozen pose, and no crosshair reacts to firing. Seven of the ten guns share the default cross (hud.gd:499).
- Only `pellet`, `bolt`, `hammer*` push enemies (E:1039-1047). Blaster, phaser, arc, frost, seeker, prism, disc, grav cause **no flinch**.

### 4.1 Shared machinery (build once)
```
Player:
  _gun_kick (m), _gun_rot (deg)      critically damped springs, k = 420, c = 34
  weapon.position = base + weapon.basis.z * -_gun_kick
  weapon.rotation_degrees.x = base_x - _gun_rot        barrel up; check the sign after fix B1
  _arm_kick passed to HeroRig: _premul(upper_arm_r, X, -_arm_kick) and chest 35% of it, next to line 290
  _bloom (0..1): += per shot, decays 4/s; drives the crosshair gap
```
New FX: `muzzle(node, kind)` (two crossed quads + cone + OmniLight, one frame at full size, gone by 0.05-0.09 s, random roll), `tracer(from, to, width, color, time)`, `impact(pos, normal, kind)` with decal, `casing`, and `beam` with a scrolling shader. Needs normals: Projectile passes `hit.normal` to `_finish` (projectile.gd:115-122).
Hit confirm for all: section 6.1.
Keep: damage, `Muzzle`/`Core`/`Blade` node names, `_fire_cd` values used by hud.gd:346-352, equip lock at 0.2 s (tests fire 0.3 s after equip), and **a 0.12 s tap must always fire** (T:762-770, 1689, 2021). Any wind-up must latch on press.

### 4.2 Per weapon

**1. Courier Blaster** (P:552-566)
- Now: 0.13 s (8 ticks, 7.5/s), 9 dmg, bolt 95 m/s, capsule 0.07 x 0.9, spread 0.008. Heat +7 against 38/s cooling: about 50 shots or 6-7 s to overheat, then 1.8 s locked.
- Character: snappy, rhythmic sidearm. Every 4th shot is a heavier "stamp": bigger bolt (0.10 x 1.3), +4 semitones, double kick; damage unchanged.
- Recoil: gun 0.045 m / 5 deg, arm 3 deg, camera (0.22, +/-0.10) deg. FOV none.
- Flash: orange 4-point star 0.22 m, 0.045 s, light energy 3 range 5. Tracer: 1.4 m orange streak with white core.
- Impact: 0.18 m scorch decal that cools over 0.6 s, 6 streak sparks along the reflected direction.
- Sound: click transient 5 ms + short zap 900->300 + 110 Hz thump. Pitch rises 1.00 -> 1.12 with heat.
- Heat: barrel emission 0 -> 6 with heat, smoke wisps past 70%, steam burst + hiss + rumble at overheat, arm shakes the gun; a tap in the 0.9-1.1 s mark of the lock could vent early (optional). Reticle: four ticks, gap 10 + bloom*8, a heat arc on the lower half.
- Enemy: micro-flinch 0.06 s, push 0.8.

**2. Thornbow Crossbow** (P:567-583)
- Now: 0.75 s, 48 dmg, 80 m/s, gravity 3, 25% random crit x1.6 (E:1008), boom at rank 2.
- Character: slow, precise, heavy. Bolts stick.
- Recoil: gun 0.09 m / 9 deg, camera (1.1, 0) deg, trauma 0.10. String and limbs snap forward 0.03 s, then a visible 0.45 s re-cock: left hand pulls, ratchet clicks x3, green glow refills.
- No muzzle flash: a green string-shimmer and a 0.3 m air ring. Tracer: thin 2.2 m green line, 0.25 s fade.
- Impact: thunk, bolt mesh stays in the surface or body 4 s, wood/metal chips x10. Bodies lurch away.
- Make crits earned, not random: bolt within the top 30% of `cfg.height`, or any hit on a staggered/frozen/lifted target. (Changes average damage a little; keep the 25% roll if balance matters.)
- Sound: twang (180 Hz + noise), 0.12 s later the thud at the hit point. Reticle: ring that closes from 18 to 12 px as it re-cocks, dot turns green when ready. "Out of bolts" gets a dry click and a red ring shake.
- Enemy: stagger 0.35 (now), push 5 -> 7; kills pin small enemies backwards 2 m.

**3. Varn Phaser** (P:894-922)
- Now: beam 45 m, 34 dps in 0.1 s ticks, 24/s drain, 22/s refill, never refills while fire is held. Sound re-triggers 10/s.
- Character: smooth, sticky, builds up. Beam width and brightness ramp 0.6 -> 1.6 over 1.2 s on target (visual).
- Recoil: constant push: gun 0.02 m with 25 Hz tremble 0.004 m, camera drift 0.15 deg/s up.
- Visual: white core 0.03 + cyan shell 0.09 with scrolling noise, muzzle iris ring spinning, contact spark fountain, molten decal trail along the wall that fades in 0.8 s.
- Sound: replace retriggers with start (0.12 s) + 1 s loop + stop. Loop pitch 0.9 -> 1.25 with ramp, separate sizzle loop at the contact point.
- Empty: beam sputters under 15%, a falling whine and click at zero; show a 25% re-fire threshold on the bar instead of flicker.
- Reticle: brackets rotate inward with the ramp. Enemy: emission climbs toward white, shudder 25 Hz, no push. Shields: cyan ripples (Excavator x4, boss.gd:274).

**4. Breaker Scattergun** (P:584-598)
- Now: 0.8 s, 9 x 7.5, 85 m/s, life 0.32 (27 m), spread 0.085 x 0.06, self-push 2.5 (moves 0.14 m).
- Character: the one that shoves the world.
- Recoil: gun 0.16 m / 18 deg, arm 12 deg, chest 6 deg, camera (2.6, +/-0.4) deg, trauma 0.22, self-impulse 5 through `_impulse` (airborne: lets Jax hop back).
- Flash: 0.6 m pink fan cone + shock ring 0.9 m, light 6 range 9, 0.07 s. Two shells pop out at the pump. Tracers: 9 short pink streaks.
- Pump: 0.28-0.55 s after the shot the fore-end racks back (0.09 m) with a clack-clack; reticle ring "racks" at the same moment.
- Hit-stop 0.035 s if 5+ pellets land within 7 m. **Merge pellet hits per target per frame** into one number, one sound, one flash (fixes B4 and the pile of nine numbers).
- Impact: 9 small decals, dust. Enemy: push 1.6 each -> 14 total at point blank with friction model, small enemies tumble; overkill sends the body flying.
- Sound: 45 Hz boom + mid crack + tail, pump separately. Reticle: wide arc pair showing the real spread cone.

**5. Arc Caster** (P:821-892)
- Now: 0.6 s, hitscan 32 m, 26 dmg, up to 4 targets x0.8, 9.5 m hops, all in the same frame, bolt lines 0.12 s.
- Character: living electricity that travels. Stagger the hops 0.05 s apart (`create_timer(0.05*i, false)`), damage applied with each arc. T:599-600 waits 0.7 s, so this is safe.
- Recoil: gun 0.05 m, camera random jitter 0.5 deg in 2 taps, coils flash in sequence.
- Visual: 3 re-randomised jagged strips over 0.18 s with branch forks, blue-violet light at each node, crackles crawl on the target for 0.6 s.
- Sound: dry snap (2 ms) + 50 Hz buzz tail; each hop +3 semitones. Idle crackle when enemies are within the 26 m cone.
- Reticle: broken lightning ring; faint lines to the first target. Enemy: 0.18 s rigid seizure (freeze animation, 40 Hz shake), stagger 0.18, robots' eyes flicker.

**6. Airmail** (P:779-819)
- Now: 1.1 s, 4 x 16, 34 m/s (40 unlocked), turn 5.5, radius 2, all four in one frame.
- Character: a gleeful swarm. Launch 0.05 s apart, left/right/left/right, each with its own puff and tiny kick (0.03 m, camera 0.35 deg). First must leave on the press tick.
- Paint: lock brackets snap onto up to 4 targets while aiming (max 1 per 0.06 s), with rising ticks.
- Flight: corkscrew offset 0.35 m that shrinks near the target, orange-teal smoke ribbon instead of flash spheres every 0.04 s (projectile.gd:100-104).
- Impact: 1.6 m burst, only the first explosion of a volley plays the full sound; others -8 dB and a pop. Trauma 0.10 each by distance.
- Enemy: knocked away from the blast 4 m/s + 2 up, stagger 0.2. Pod lights show reload 1-4.

**7. Frost Lance** (P:768-777)
- Now: 0.15 s (9 ticks), 6 dmg, 70 m/s, life 0.55 (38 m), 5 hits freeze (0.2 chill each, E:1021).
- Character: a freezing stream you paint with.
- Visual: shards alternate left/right 0.05 m, cold mist cone from the muzzle, frost creeps along Jax's sleeve with use. Targets gain an ice shader `frost = _chill` (0-1) so progress is visible; add a chill ring on the health bar.
- Recoil: gun 0.02 m, camera 0.08 deg; soft. Movement stays full.
- Freeze moment: hit-stop 0.05, crack + chime, ice shell grows 0.12 s with overshoot. Shatter kill: 14 ice chunks, glassy crash, chill splashes 0.4 to enemies within 4 m.
- Sound: soft "tsst" + glass tick, pitch random +/-12%, airy loop under it. Reticle: six-point flake that fills. Enemy: speed x(1 - 0.6*chill), animation slowed the same.

**8. Prism Cannon** (P:612-724)
- Now: 1.2 s charge (-0.15 per rank, min 0.6), 14 + 76 x charge, 95 m piercing, full at 0.98, `phaser` hum every 0.14 s.
- Character: the held breath. 
- Charge: three lens rings align one after another at 33/66/100%, light bends in, Jax braces (speed x0.6), camera arm 4.4 -> 3.6 and FOV -8, low-pass the music slightly, rumble 0.1 -> 0.6. At full: chime (exists), white glint, slight tremble; a late hold over 2 s adds shake.
- Fire (full): hit-stop 0.06 s, white frame at 12% for 0.03 s, recoil gun 0.22 m / 20 deg, camera (3.2,0), trauma 0.45, self-push 7 through `_impulse`. Beam: white core 0.12 s, rainbow bands spread to 1.4 m, refraction ghosts, long after-glow line 0.5 s, wall burn 0.8 m.
- Partial: small pink beam, no hit-stop.
- Sound: rising shepard-style tone + glass harmonics; release = huge glass-organ crack + sub. Reticle: triangle whose sides draw in; corners flash when full. Enemy: stagger 0.4, push 8, spectral edge flash; each pierced target +2 semitones ping.
- Keep full charge <= 1.2 s: tests hold 1.6 s and a 0.4 s tap must not count as full (T:1456-1464).

**9. Grav Sling** (P:727-739, grav_well.gd)
- Now: orb 30 m/s, gravity 4, well 6 m for 2.2 s, tick 6 each 0.5 s, pulse 40.
- Character: heavy, slow, inevitable.
- Recoil: gun pulls **forward** 0.08 m first (0.05 s), then back 0.14 m; camera (-0.6 then 1.0); trauma 0.12. Muzzle: inward particle suck, then a violet pop.
- Orb: distortion sphere with trailing debris, whooping doppler sound.
- Well: screen distortion shell, loose props, pickups and dust spiral in, enemies flail (random tumble axis per enemy instead of the shared z sway E:838), low rising drone 0.7 -> 1.4 pitch over its life so the collapse is predictable, vignette-free. Last 0.25 s: silence and shrink.
- Collapse: hit-stop 0.06, trauma 0.5 by distance, ring + dust, enemies thrown outward 9 m/s + 6 up (now they are dropped at -3, E:819), sub drop.
- **Keep** duration, radius and pulse timing: clamps, doors and anchors test on them.
- Reticle: circle at the predicted landing point (simulate gravity 4). HUD already shows the fraction.

**10. Ricochet Disc** (P:742-753, ricochet_disc.gd)
- Now: 34 m/s, home 42, 26 dmg x (3 + rank), assist 7 deg, chain 16 m, pitch steps +0.12 per hit (line 172), catch blip.
- Character: a rhythm toy.
- Throw: full-arm sidearm clip 0.22 s (use swing1 upper body at double speed; disc leaves on the press tick), camera yaw 0.7 deg into the throw.
- Flight: spin blur disc, teal ribbon 0.25 s, singing tone panned by position.
- Each hit: 0.03 s disc-only pause (not global), pentatonic ladder: 0, 2, 4, 7, 9, 12, 14 semitones; ring burst grows with hits.
- **Catch**: Jax raises the hand, slap + chime, gun kick 0.06 m, rumble 0.3/0.08 s. Throw within 0.25 s of the catch = "perfect catch" with brighter trail (visual, or +15% damage).
- Reticle: empty hand = hollow ring with a small arrow showing where the disc is. Enemy: spin-flinch 90 deg, stagger 0.2, push 3 along the disc's path.
- No slow motion on disc hits until section 11 items L1 and L2 are fixed.

**Weapon switch** (P:286-293): a UI beep and an instant swap. Add 0.18 s: old gun drops 0.15 m out, new one rises with an overshoot, each with its own ready sound. A hold-RB radial wheel at time scale 0.25 for ten guns (pad has only LB/RB cycling, game.gd:88-89). Add a last-weapon key (R is bound to "reload" and unused).

---------------------------------------------------------------------------------------------------
## 5. Taking damage, low health, death, healing

| Item | Now | Change |
|---|---|---|
| Hurt | i-frames 0.35 s, push 6 + 2.5 up, `hurt` clip 0.25 s, vignette 0.6 fade, 1 sound (P:982-1001, hud.gd:197) | Hit-stop 0.05 (0.08 for >= 20 dmg). Set shader `flash` 1 -> 0 over 0.18 s on all HeroRig ShaderMaterials (keep the array from `_apply_materials`). Push through `_impulse`: 7 light, 11 heavy. Flicker the model at 15 Hz during i-frames. i-frames 0.5 (check that test health deltas are read as "lower", not exact). |
| Direction | None | Red arc on a 140 px circle round the crosshair at the attacker's angle, 0.8 s. Needs `from`: change P:997 to also call `on_player_hurt_from(from, amount)`; keep the old one-argument method. |
| Flinch | One clip | Four-way: rotate spine by +/-14 deg toward the push; stumble 0.35 s for heavy hits, cancellable by dash. |
| Near miss | None | Enemy projectile within 1.2 m that does not hit: whizz sound panned, reuse projectile.gd:105 segment test. |
| Low health | Vignette pulse below 30% (hud.gd:208) | Heartbeat 70 -> 120 bpm, music low-pass 20 kHz -> 1.8 kHz, saturation x0.75, Jax's limp/pant idle, a Pip bark once per 45 s. Bar: ghost segment that drains 0.5 s late and a shake. |
| Death | `dead = true`; Jax just stands there while the screen fades for 1.0 s | Funny pratfall: slow motion 0.25 for 0.5 s real time, launch 5 up + 4 back, spin, land face down, one boot-jet fizzle, Pip shines a light or facepalms. New clip `ko`. Fade starts at 0.9 s. The handlers `await hud.fade_to(1.0, 1.0)`; add the delay in one helper, not ten copies. T:320 waits 3.5 s after death; keep the total under 3.0 s. |
| Respawn | Fade up and a line (jungle.gd:1119-1123) | Pip's tether beam drops Jax from 3 m, light landing squash, ring, 1.5 s of i-frames, whoosh. |
| Healing | Silent regen 5/s after 5 s that emits `stats_changed` every tick (P:501-503); pickup +20/25 with a beep | Regen: green rim pulse and soft hum on start, emit at 5 Hz. Pickup: 0.4 s green upward spiral, number "+20", bar sweeps, breath-out voice. |

---------------------------------------------------------------------------------------------------
## 6. Enemy reactions

### 6.1 Every hit
Now: number, `hit` sound, model scale pop to 1.12 for 0.12 s (E:1033-1053), hit marker for 0.15 s even on blocked "0" hits (hud.gd:195).
- White flash: `flash` uniform on the new glb shader, 1.0 for one frame then 0 over 0.09 s. Until models arrive use `material_overlay` (additive white, per-instance) on every MeshInstance under `_model`.
- Replace the scale pop with a directional squash: 0.92 along the hit axis, 1.05 across, 0.10 s. The pop also fights `_model.scale` set by code elsewhere; keep one tween handle and kill it before starting another.
- Hit marker kinds: normal white-gold 0.12 s; crit larger, orange, rotating; **blocked** grey shield tick, no cross; **kill** red, 1.4x, 0.25 s plus a distinct "tock".
- Extend without breaking the 25+ `call_group("hud","damage_number",pos,amount,crit)` calls: add optional `kind := ""` as the 4th argument; treat amount 0 as blocked and show a shield icon instead of "0".
- Numbers: pop scale 1.5 -> 1.0 in 0.08 s, fling sideways with gravity, stack within 0.25 s into one growing number per target.

### 6.2 Flinch, stagger, knockback
`_impulse` on Enemy: `velocity = steering + _impulse`; ground friction 22 m/s2, air 2 m/s2. Distance = v^2/(2*22): 6 -> 0.8 m, 11 -> 2.75 m, 14 -> 4.5 m. Clamp so walkers are not thrown off sky mesas by light hits (Halcyon, Seren; falling counts as a kill, E:722). Scattergun and finisher may (Mags promises it, halcyon.gd:933).

| kind | push | up | stagger s | extra |
|---|---|---|---|---|
| blaster | 0.8 | 0 | 0.06 | upper body only |
| frost | 0.3 | 0 | 0 | slow by chill |
| phaser | 0 | 0 | 0.05 repeating | shudder |
| pellet | 1.6 each | 0.3 each | 0.12 each, max 0.5 | |
| bolt | 7 | 1 | 0.35 | |
| hammer / heavy | 6 / 11 | 1.5 / 9 | 0.35 / 0.9 | |
| arc | 0 | 0 | 0.18 | seizure |
| seeker | 4 | 2 | 0.20 | from blast point |
| prism / prism_full | 3 / 8 | 0 / 2 | 0.15 / 0.4 | |
| disc | 3 | 0.5 | 0.20 | spin |
| grav | 9 out | 6 | 0.6 | |
| tether | existing | | 0.7 | |

Divide by weight: scrapper, hornet, duskhound 0.8; trooper, aegis, magmite 1.0; bulwark, duneborer, rimeback 1.5; bruiser, golem 3.0; elites x1.5. Duskhounds are described as "quick to rattle" (E:13) but no code does it: give them stagger x1.6.
Flinch pose: rotate the torso away from `from` by `14 deg / weight`, spring back 0.18 s. Today stagger is one fixed z wobble (E:973).
Poise: elites and heavies ignore stagger until 25% max hp is dealt in 3 s, then take a 1.2 s "guard broken" stagger with a crack sound.

### 6.3 Deaths (E:1091-1138)
Now: `queue_free()` on the same tick, one generic burst. **Keep `defeated.emit(self)`, group removal and loot on the same tick** (quests and tests rely on it: T:474, 640, 880), but detach `_model` first: `remove_child(_model); level.add_child(_model)`, animate it 0.5-1.6 s, then free. Disable its shadows and cap live corpses at 8.

| Type | Death (all bright and comic, no gore) |
|---|---|
| scrapper | Head pops off on a spring, body runs in a circle 0.7 s, trips, bursts into 8 bolts and a rolling wheel |
| hornet | One rotor quits, corkscrews down trailing smoke with a falling whine, bounces once, poof |
| trooper | Recall beacon misfires twice (blink, blink), he looks at his wrist, zips up in a blue column leaving his boots |
| aegis | Shield shatters outward first, then the recall takes him mid-salute |
| bulwark | Tips over backward onto the shield, slides 2 m, then recall |
| bruiser | Arms windmill, topples like a tree 0.8 s, ground thump (trauma 0.35), chain of 3 pops, giant spring launches the head |
| rimeback | Sneezes a snow burst, digs a hole in 0.5 s, white tail wiggle, gone (it flees, E:1102) |
| duneborer | Deflates like a balloon, whips round in the air 1 s, plops into the sand |
| duskhound | Yelp, stripes flash, bolts away with paw-print sparks (it flees, E:1108) |
| magmite | Shell cools to black, cracks glow, pops like popcorn into 6 hot pebbles that hiss out |
| golem | Core dims, blocks fall one at a time from the top (0.08 s apart), brass ring rolls away |

By weapon: frozen = shatter into ice; prism_full = dissolve into light bands; lifted = compacted to a cube; hammer_heavy = home run (fly 14 m, twinkle star, no `queue_free` until 0.9 s).
Last enemy of a group: slow motion 0.35 for 0.35 s.

### 6.4 Loot
Now: one credit pickup worth all the credits, +35% health, +40% bolts (E:1129-1136); magnet 4.5 m at 6 + (4.5-d)*5 (pickup.gd:94-100).
- Burst: split credits into 3-8 coins (sum unchanged), velocity 4 out + 6 up, 0.45 s before the magnet starts, bounce ticks.
- Magnet: 6 m; after it catches, speed `4 + 34*t` (accelerating, never escapes), slight orbit, trail. Keep "do not pull health when full".
- Pitch ladder: `Sfx.coin()` holds `_coin_n`, reset after 0.6 s; semitones 0,2,4,5,7,9,11,12 then hold; volume -6 dB; soft chime at 8+. Remove the +/-5% random pitch (sfx.gd:31) for these.
- HUD: coins fly to the counter, which rolls up and pulses to 1.15.
- `Pickup._physics_process` finds the player every tick (pickup.gd:72): cache it once there are more coins.

---------------------------------------------------------------------------------------------------
## 7. Bosses

take_damage in all eleven does number + spark + `hit`/`clang`; none flashes, flinches or stops time, none plays a phase cut.

| Boss (file:line of take_damage) | Vulnerability rule | Phase trigger |
|---|---|---|
| Excavator boss.gd:269 | shield: phaser x4, else x0.15; stun x1.5 | 50% |
| Korr korr.gd:284 | barrier: hammer x3, else x0.08; stun x1.5 | 60%, 30% |
| Warden warden.gd:284 | x0.1 until both hands break | hands, 40% |
| Juggernaut juggernaut.gd:336 | x0.1 with drones up | drones, 40% |
| Magmaw magmaw.gd:363 | only while head is down/frozen | each spike |
| Ascendant ascendant.gd:352 | 6 s after prism_full | 2/3, 1/3 |
| Titan titan.gd:521 | 7 s kneel after clamps; grav x0.5 | 2/3, 1/3 |
| Executor executor.gd:449 | 7 s after 3 drones shorted | 2/3, 1/3 |
| Liquidator liquidator.gd:463 | 7.5 s after 3 plates | 2/3, 1/3 |
| Receiver receiver.gd:520 | 8 s after both ports | 2/3, 1/3 |
| Thunderhead thunderhead.gd:336 | only from above | 2/3, 1/3 |

Shared `BossFeel` helper, called from these spots (do not restructure the bosses):
1. **Damaging hit**: flash the exposed part, gold sparks, a deeper "good hit" sound; the bar shows a trailing white chunk that drains after 0.4 s, plus tick marks at phase points.
2. **Blocked hit**: dull ping, ripple at the hit point, grey tick, bar shakes 2 px. Pip hints already exist.
3. **Vulnerable window opens** (`_expose`, `_kneel`, `_drop_shield`, `_break_barrier`, `_freeze`, shield break, hands broken): hit-stop 0.10, slow motion 0.35 for 0.5 s, trauma 0.5, music duck -8 dB for 0.6 s, a big ring countdown round the weak point for its 6-8 s, ticking in the last 2 s.
4. **Phase change** (`phase_changed`): clear enemy projectiles in the arena, 1.2 s of boss invulnerability with a roar pose, shockwave push 6 m/s with no damage, camera nudge toward the boss 0.6 s, bar segment shatters, next music layer. Reinforcement spawns stay as they are. Tests hit bosses again 0.5-1.0 s after a phase change with direct `take_damage` (T:1583-1609, 1872-1902, 2211-2241): **invulnerability must not reject those**; make it cosmetic or skip it when `CC_TEST` is set.
5. **Final blow** (`_die`, `_beaten`, `_shatter`, `_wreck`, `_free_serpent`, `_fall`): on the killing hit: hit-stop 0.18 s, then time scale 0.2 easing to 1.0 over 1.1 s real time, camera orbits 25 deg and pushes in 2 m, music cuts to silence, one bell; then the existing collapse tweens with trauma 0.9 at impact. All queued projectiles fizzle.
6. **Victory**: on `defeated`: fanfare sting, `player.model.cheer()` (unused today), Pip loop-the-loop, 12-20 coins (only the Excavator drops loot now, boss.gd:315), XP bar fills on screen, "DELIVERED" stamp card 1.6 s. Fire before the dialogue starts; the level scripts open dialogue from `defeated`, so show the card inside the 1.0-1.4 s interval already in the fall tweens.

Tests wait 2.5-4.5 s after a killing blow (for example T:693, 940, 1609, 1902, 2241, 2754, 3207, 3685). Slow motion scales tweens and those waits together, so timings hold as long as both use scaled time.

---------------------------------------------------------------------------------------------------
## 8. Traversal and world feedback

| Moment | Now | Change |
|---|---|---|
| Jump pad (halcyon.gd:622) | `boost` + ring; arc 1.37-1.9 s, apex 2.6-12.6 m above the start | 0.10 s squash into the pad, pad plate dips and springs, FOV +8, speed lines, arms-forward pose, wind loop, landing ring on the target mesa, heavy landing. Keep `t` and `launch_to`. Snapping onto the pad centre must happen before `launch_to` reads the position. |
| Doors, gates, barriers | Mostly `visible=false` + `complete` | 0.35 s dissolve or slide, sparks at the edge, latch clunk, light turns green, trauma 0.1. Colliders must still switch at once (tests read `collision_layer`). |
| Switches, terminals (Interactable) | `interact()` only calls the action (interactable.gd:26) | Jax reaches out (0.25 s arm clip), prompt pops to 1.15 and shrinks, key-press blip, holo ripple. Prompt text appears instantly: fade 0.12 s with a small rise. |
| Pip hack | Beam + sparks + bar (pip.gd:136-183) | Rising 5-note ladder with progress, screen glitch on the target, finish chord, Pip backflip. |
| Tether anchor in range | Ring turns yellow (tether_anchor.gd:59) | Soft click when a target is acquired, HUD ring snaps from 1.6x to 1x. |
| Objective done | `objective` arpeggio, label text swaps (game.gd:231) | Tick mark stroke 0.2 s, old line slides out, new types in, chime one step higher per count (n/total). |
| Quest complete (game.gd:247) | One line in the left feed + `complete` | Parcel-stamp card centre-top for 2.0 s: title, credits count up, XP bar fills, stamp thump (trauma 0.15, rumble), Jax `cheer()` if grounded and no enemy within 25 m. |
| Level up (game.gd:158-166) | One line + `levelup`; the signal has no listener | Connect `level_up` in hud.gd and player.gd: gold ring from the feet, 12 rising sparks, 0.3 s slow motion at 0.5, health bar extends visibly, badge spins, "LEVEL n". `complete_quest` fires complete and level-up in the same frame: queue the cards 0.9 s apart. |
| New weapon (jungle.gd:719, 853, 925; halcyon 936; tessaly 1271; solenne 1212; embrys 1245; oriel 1301; kaldra 1211; meridian 1141; glider vesper.gd:1034-1038; tether seren; uplink haven) | `pickup` + one text line | Item-get moment, 1.8 s, skippable: gun held overhead in a slow turntable, rays behind, unique 4-note jingle, name and one-line pitch, key icon. One shared `hud.item_get(id)`; keep `give_weapon` and `equip` immediate because tests check right after `skip()`. |
| Checkpoint | Silent | Small flag icon + soft two-note. |
| Race rings (solenne.gd:1551) | Pitch +0.05 each | Whole-tone ladder, ring bursts forward, FOV +3, 0.2 s speed streaks. |

---------------------------------------------------------------------------------------------------
## 9. Hit-stop and slow motion: how to build it here

One autoload `Feel` (process_mode ALWAYS), the only code allowed to write `Engine.time_scale`:
```
var base_scale := 1.0          # a test runner may raise this
var enabled := OS.get_environment("CC_TEST") == ""
var _stop := 0.0               # unscaled seconds left
var _slow := 1.0; var _slow_t := 0.0; var _slow_out := 0.0
func hitstop(sec): if enabled: _stop = maxf(_stop, minf(sec, 0.18))
func slowmo(scale, hold, out)
func _process(delta):
    var real := delta / maxf(Engine.time_scale, 0.0001)
    ...
    Engine.time_scale = base_scale * (0.05 if _stop > 0 else current_slow)
```
Rules:
- **Use 0.05, never 0**, and never use `get_tree().paused` for it (B7).
- Count time with unscaled delta as above, not `Time.get_ticks_msec()`, so it also works with `--fixed-fps`.
- In Godot physics ticks keep running at 60 per real second with a smaller delta, so `is_action_just_pressed` still works during a stop and buffered presses survive.
- Budget: at most 0.12 s of stop in any 0.5 s window; none from automatic guns, frost, phaser or seekers. Accessibility slider 0-100%.
- Sound does not slow down with `Engine.time_scale`. For slow motion set `AudioServer.playback_speed_scale` to about 0.7 or low-pass the effects bus; for hit-stop leave audio alone.
- Reset to `base_scale` on scene change, menu open and `_exit_tree`.
- HUD, crosshair and hit marker should animate with unscaled delta.

Code that runs **per tick instead of per second** and will spam or overspeed during slow motion: E:518 and executor.gd:406 (sparks every tick of a charge), liquidator.gd:288, receiver.gd:288, pip.gd:169 (sparks), titan.gd:479 (a `phaser` sound every tick, which also eats voices), E:940 (rotors +0.9 per tick), boss.gd:267 (+0.01 per tick), humanoid.gd:204-209 (0.15/0.2 lerps), P:352 (swim 0.1 lerp). Give each a small timer or multiply by delta*60.

---------------------------------------------------------------------------------------------------
## 10. Controller rumble

None is used: no `start_joy_vibration` in the project. Add `Feel.rumble(weak, strong, sec)` -> `Input.start_joy_vibration(0, weak, strong, sec)`, only if the last input came from a pad, with an on/off setting next to menus.gd:205. Take the maximum of overlapping requests.

| Event | weak / strong / s | Event | weak / strong / s |
|---|---|---|---|
| blaster shot | .15 / 0 / .05 | hurt light / heavy | .3/.5/.15, .5/.9/.28 |
| crossbow | .3 / .3 / .08 | land medium / heavy | .2/.1/.08, .3/.6/.18 |
| phaser loop | .12 / 0 / refresh .1 | dash | .35 / .1 / .10 |
| scattergun, then pump | .5 / .9 / .14, .3 / 0 / .04 | double jump | .2 / 0 / .06 |
| arc | .6 / .2 / .10 | jump pad | .4 / .7 / .25 |
| seeker, 4 pulses | .3 / .2 / .05 | tether latch / zip | .5/.3/.08, .15/0/loop |
| frost | .08 / 0 / .05 | glider updraft | .15 / 0 / pulse .3 |
| prism charge -> fire | ramp .1->.6 / 0, 1 / 1 / .25 | low-health heartbeat | .25 / 0 / .08 double |
| grav throw / collapse | .3/.5/.15, .4/1/.30 | boss stomp by distance | .4 / 1 / .30 |
| disc hit / catch | .25/0/.04, .3/.3/.08 | boss killed | 1 / 1 / .60 |
| melee hit / finisher | .3/.5/.08, .5/1/.16 | quest stamp, level-up | .3 / .4 / .12 |

---------------------------------------------------------------------------------------------------
## 11. Clock audit

### 11.1 Every use of `Time.*` (complete list; all are `get_ticks_msec`)

**LOGIC: must change**
| Id | Where | Effect |
|---|---|---|
| L1 | combat/executor.gd:82 and :207 (`Drone.shorted_at`, SHORT_TIME 2.6 s) | The "all three drones together" window is real time. Slow motion makes it *harder*, a fast test runner makes it easier, a machine slower than real time makes the test fail at random. |
| L2 | combat/chime_lock.gd:97, :112 (`Chime.struck_at`, WINDOW 2.5 s) | Same for the waystones. Line 82 reads the same stamps for the glow and swing, so change it with them. |

Fix: a per-object game clock. Executor: `_anim` already accumulates delta, so `d.shorted_at = _anim` and `boss._anim - shorted_at < SHORT_TIME`. ChimeLock: use `_t`. The reset values of -100.0 keep working. Both nodes stop counting while the tree is paused, which also fixes "pause cancels the window".

**LOGIC, minor**
| Where | Effect |
|---|---|
| E:1025 `last_hit` with hud.gd:440 | Decides whether enemy health bars show (6 s). Both sides use the same clock; harmless but change together, for example a `since_hit` float on Enemy. |
| world/oriel.gd:65 (`GlassWall._hint_at`) | 6 s gap between Pip hints |
| world/kaldra.gd:64 (`GravDoor._hint_at`) | 6 s gap between Pip hints |

**COSMETIC** (keeps pulsing through hit-stop; fine to leave)
P:539 grav core pulse; P:634 prism core pulse; P:913 (twice) phaser beam width; humanoid.gd:215 idle breathing; npc.gd:77 marker bob; hud.gd:209 low-health pulse; hud.gd:266 uplink bracket; hud.gd:288 and :292 tether ring; hud.gd:434 waypoint; jungle.gd:625 town beacon; halcyon.gd:581 pad rings; embrys.gd:981 gauge light; kaldra.gd:953 stair glow; tessaly.gd:952 vault blink and drill bob; solenne.gd:959 broken pump rotor.

**LOG ONLY** (build times): jungle 40/53, halcyon 59/70, meridian 57/77, haven 62/83, seren 93/112, embrys 56/75, kaldra 105/125, vesper 73/92, tessaly 48/64, solenne 55/71, oriel 96/117; T:315 print.

`Time.get_unix_time`, `get_ticks_usec`, `OS.delay` and `Engine.time_scale` are not used anywhere.

### 11.2 Running tests faster than real time
- Use `--fixed-fps 60` (delta stays 1/60). Do **not** raise `Engine.time_scale`: physics delta grows with it, so lerp rates, shape sweeps and the 1/60 arithmetic in section 12 all change.
- Fix L1 and L2 first or meridian results become meaningless under any non-real-time run.
- `create_timer`, tweens and `get_physics_process_delta_time()` follow scaled/fixed time, so the test's own waits are fine.

### 11.3 Gameplay `create_timer` calls (game time, but they ignore pause: B7)
P:370, 408, 945, 946, 1013. titan 401, 434. juggernaut 249, 278, 299. executor 335, 359. liquidator 353, 399, 453. receiver 378, 424, 504. korr 234. ascendant 254, 282, 300. thunderhead 253. boss 309, 314. warden 240. magmaw 282. stormfront.gd:364. fx.gd:84, 118 are clean-up only.

---------------------------------------------------------------------------------------------------
## 12. What tuning must not break

### 12.1 Jumps and heights the levels require
| Where | Requirement | Margin today | Limit |
|---|---|---|---|
| **Kaldra Sky Stair** foundry.gd:85-87, kaldra.gd:455-483. The only way up | 16 plates 3.4 x 3.4 m, centres 3.6 m apart (edge gap 0.2 m), each **+1.30 m** | single jump 1.52: **0.22 m** | single jump apex >= 1.45 m |
| Sky Stair first plate | top at 3.75, ground 2.0 (local noise is flattened there): **+1.75 m**; also reached from the side | needs the double jump (2.86) | double >= 2.0 m |
| Sky Stair last plate to the plank | 23.25 -> 24.0 = +0.75 m, edges touch | easy | - |
| Halcyon Gauntlet stands skyport.gd:526-533 | three tiers of 0.8 m. Optional | easy | - |
| Halcyon jump pads skyport.gd:35-46 | ten ballistic flights of 38-57 m, height change +/-5 to 6 m, 1.37-1.90 s, landing on 6 m radius islets or 16-40 m mesas | exact if untouched (log: landed 0.8 m, 0.8 m off centre) | gravity must stay 22 and no drag while `_launch_t > 0` |
| Seren gaps garden.gd:18-32 (rim to rim) | landing-terrace 24.9 and yard bridges are walked. Tether only: terrace-spire_east 17.5, terrace-spire_south 34.0 (1 hang), landing-spire_west 52.2 (2), yard-heart 95.7 (4), landing-seed_0 18.4, landing-seed_2 **11.2**, yard-seed_3 22.7 | sprint double jump reaches 12.3 m, with air dash 18.5 m: seed_2 can already be jumped; spire_east and seed_0 nearly | keep double jump + dash at or below about 19 m so spires still need the tether |
| Tether reach | anchors at rim inset 5 m (2.5 on seeds), hang anchors 17-21 m apart | reach 34 m | do not cut reach; leave `hold` offset -1.75 |
| Vesper mast deck stormfront.gd:22, vesper.gd:416 | deck 9.25 m above the mesa, vent top 13 m | glider only (log: rose to 29.3, deck 29.2) | updraft 9 m/s; vents reach mesa top + 7 |
| Vesper mesas | tops 22-40 m, vents 18-24 m away from centres | glide 9 m/s, sink 2.6: 3.46 m forward per metre lost | glide ratio >= 3 |
| Thunderhead | hull at 12 m, damage only if Jax is above `top_y() - 0.5`; Eye vents 22 m high at radius 19 | log: rose 14.7 vs hull 11.7 | - |
| Solenne race solenne.gd:7, dunes.gd:20 | 198 m of straight line from town through 6 rings in **40 s** | sprint 19.8 s, walk 30.5 s | average >= 6.5 m/s including dunes |
| Oriel causeway | walked; ledge 2.4 m is a ramped terrain edge | - | - |
| Embrys lava escape embrys.gd:1007 | thrown 9 out + 11 up, burn repeats after 0.7 s | - | faster falling shortens the throw: raise 11 to 13 if fall gravity x1.4 applies to it, or exempt it |

I found no other platforming. Mossgate, Tessaly, Oriel, Meridian and Haven are crossed on foot; Haven and Verdance have one swimmable river. Prop shapes in structures.gd and the glb work may add steps: keep required ones under 0.14 m or ship the step-up.

### 12.2 Boss floor hazards that are jumped
Single jump today is above 0.35 / 0.6 / 0.8 / 0.9 / 1.05 / 1.4 m for 0.65 / 0.58 / 0.52 / 0.47 / 0.42 / 0.22 s (sim). Proposal, held: 0.72 / 0.65 / 0.60 / 0.57 / 0.50 / 0.32. Proposal, tap: 0.52 / 0.43 / 0.37 / 0.30 / 0.10 / 0.

| Hazard | Must be above | Danger time | Note |
|---|---|---|---|
| Excavator wave boss.gd:250 | 0.9 m | 0.13 s (18 m/s, +/-1.2) | |
| Warden sweep warden.gd:274 | 1.0 | 1.4 / (1.15 r) s | |
| Juggernaut wave juggernaut.gd:318 | 0.8 | 0.16 s | phase 3: second wave 0.6 s later, needs re-jump or double |
| Magmaw ring magmaw.gd:439 | 0.9 | 0.22 s | |
| Ascendant ring ascendant.gd:335 | 0.9 | 0.20 s | |
| **Titan beam** titan.gd:488 | **1.4** | 2.0 / (0.885 r) s | a single jump clears it only beyond about 10 m from the source; a tap jump never does |
| Titan / Executor wave titan 503, executor 431 | 0.9 | 0.20 s | |
| Liquidator laser liquidator.gd:442 | 1.05 | 1.6 / (1.96 r), 2.24 in phase 3 | tap jump is marginal |
| Receiver ring receiver.gd:458 | 0.35 | 0.11 s | phase 3 second ring 0.9 s later: single-jump air time must stay under about 0.85 s |
| Receiver beam receiver.gd:493 | 0.6 | 1.6 / (1.85 r) | |

### 12.3 Test expectations tied to speeds, damage or timing
_test.gd prints values; it asserts nothing, so **a broken traversal does not fail, it only prints a different line**. Add real checks before tuning. Suggested ones, with the current log value:

| Test line | Depends on | Current |
|---|---|---|
| T:461 jump pad | pad arc | mesa `isle_n` |
| T:1770-1776 stair | plates only (teleports, does not jump) | "3 / 4" is the existing baseline, not a regression |
| T:2482-2484 bridge walk 5.0 s | walk 6.5 | x -80.4, isle terrace |
| T:2617-2622 Living Bridge 6.0 s | walk 6.5 | (-4.4, 10.0, 74.4), on floor |
| T:2889 path 3.0 s; T:2959 gate 3.5 s | walk 6.5 | north true |
| T:3450-3453 outrun lightning 1.5 s | walk speed and start acceleration | no damage |
| T:3487-3494 ramp 7 s | walk 6.5, 50 deg slope | y 19.3 |
| T:3649-3655 sidestep the gale | walk 6.5 | no damage, though by my arithmetic the margin looks thin; treat as fragile |
| T:3152-3162 jump the stomp, T:3187-3196 jump the beam | **one-tick tap** of jump | no damage. With variable height a tap must still give >= 1.0 m; the proposal gives 1.06 |
| T:2439-2447 ride | zip finishes within 3.5 s, then +0.1 s | all hangs ok |
| T:3285-3328 glide_ride | rise within 9 s, steer within 8 s, stop within 1.4 m | 0.1-1.0 m off |
| T:3391 plain glide | fall 2.60 | vy -2.60 |
| T:293 melee | six one-tick presses 0.45 s apart kill 45 hp | DEAD |
| T:570-611 arc on a valve from 9.2 m; T:1137 frost 2.4 s hold gives 9 hits; T:1242 Magmaw 1.6 s holds | fire rates, projectile life, spread | lit true |
| T:1456-1467 prism | tap 0.4 s not full, 1.6 s full | false, true |
| T:1750-1754, 1834, 1859 grav | flight + 2.2 s well inside 3.4-3.6 s | true |
| T:2082-2095 disc round trip in 3.4 s; T:2191-2197 drones 1.2 s after the throw | disc 34/42 m/s | hounds hit, exposed on the second throw |
| T:826-834, 909-911, 1868, 2207, 2716, 3112, 3616 seekers | 1.0-1.6 s flight | hp drops |

Damage arithmetic the tests rely on: Excavator 1200 hp - 700 -> phase 2, then 500 phaser x4 breaks 140 shield, 700 x1.5 kills. Korr 1500. Warden hands 260: 140 hammer x2; 1150 -> phase 3 at 40%. Juggernaut 2400: 1500 -> below 960. Magmaw spike 320: 400. Titan 1200 + 1200 crosses 2/3 and 1/3 only after seeker damage. Executor 1200s, Liquidator 1250s, Receiver 1450s. A magmite freezes after 5 frost hits (6 sent). **Keep base damages, hp and multipliers; change feel only.**

`respawn()` is the tests' teleport: do not put the respawn animation or i-frames inside it without a flag, or 200+ teleports slow down and damage checks read zero. The new i-frame time should live in the level death handler.

---------------------------------------------------------------------------------------------------
## 13. Ranking by felt improvement per effort

Effort: S under 40 lines, M under 150, L more.

| Rank | Change | Effort | Files |
|---|---|---|---|
| 1 | Turn the guns round (B1, B1b) and hide the gun while swinging (B6) | S | player.gd, enemy.gd, korr.gd, _test.gd:3860 |
| 2 | Hit flash + kill/blocked hit markers + merged pellet numbers | S-M | enemy.gd, hud.gd, shader |
| 3 | `_impulse` friction model: lunge, knockback, recoil finally move things (B2) | S-M | player.gd, enemy.gd |
| 4 | Landing, footstep, dash and double-jump sound + dust | S | player.gd, hero_rig.gd, sfx, fx |
| 5 | Feel autoload: hit-stop on melee, hurt, prism, boss break | S-M | new, player.gd |
| 6 | Trauma shake + camera kick springs + aim ray without shake | M | player.gd |
| 7 | Gun and arm recoil springs, real muzzle flashes, ten separate sounds | M | player.gd, hero_rig.gd, fx, sfx |
| 8 | Voice pool 32 with priority (B4) | S | sfx.gd |
| 9 | Stagger interrupts attacks (B3) + per-weapon stagger table | S | enemy.gd |
| 10 | Move Pip out of the crosshair (B9) | S | pip.gd |
| 11 | Jump arc and variable height, accel by move_toward | S | player.gd (watch section 12) |
| 12 | FOV by speed (sprint, dash, zip, pads) | S | player.gd |
| 13 | Coin burst, stronger magnet, pitch ladder | S | enemy.gd, pickup.gd, sfx.gd |
| 14 | Final-blow slow motion + cheer + victory card | M | Feel, bosses, hud |
| 15 | Rumble | S | Feel, menus |
| 16 | Melee buffer, distance-solved lunge, trail, contact timing | M | player.gd, hero_rig.gd |
| 17 | Item-get, quest and level-up cards | M | hud.gd, game.gd |
| 18 | Per-type comic deaths | L (after the new models) | enemy.gd |
| 19 | Jax KO clip and respawn drop | M | jax.py, player.gd, levels |
| 20 | Vertical camera damping, shoulder collision, look-ahead | M | player.gd |
| 21 | Per-weapon crosshairs, lock brackets, damage direction arc | M | hud.gd |
| 22 | Weapon character extras (seeker ripple, arc hops, pump, re-cock) | M | player.gd |
| 23 | Boss framing, phase beats, countdown ring | M | player.gd, bosses, hud |
| 24 | Pad curve, aim assist, lock-on, weapon wheel | M | player.gd, hud.gd, menus |
| 25 | Glide dive/bank, swim pose, step-up | M | player.gd, hero_rig.gd |

Suggested order of work: L1 and L2 clock fixes and real test checks first, then 1-10 in one pass (most are independent), then movement (11) alone so any traversal change is easy to trace.

## 14. Open points
- The gale-sidestep test passes in the log although the arithmetic suggests it should be close; I did not find why.
- What SpringArm3D does when its sphere starts inside a wall (camera at the pivot or passing through) was not checked in the engine.
- `project_ray_*` including h/v offset, and per-tick physics delta scaling with `Engine.time_scale`, are from my knowledge of Godot 4, not from a run here.
- Recoil sign on `_gun_rot` depends on fix B1 and should be confirmed with one screenshot.
