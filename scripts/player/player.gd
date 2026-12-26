class_name Player
extends CharacterBody3D
## Jax Vega: third-person movement, camera, guns, Stamp Hammer melee, dodge and interaction.

signal died
signal postmark_used(from: Vector3, to: Vector3)

const WALK_SPEED := 6.5
const SPRINT_SPEED := 10.0
const AIM_SPEED := 4.5
const SWIM_SPEED := 3.5
const JUMP_VELOCITY := 8.4
const DOUBLE_JUMP_VELOCITY := 7.8
const GRAVITY := 22.0
const DASH_START := 24.0
const DASH_END := 11.0
const DASH_TIME := 0.22
const GUNS := ["blaster", "crossbow", "phaser", "scattergun", "arc", "seeker", "frost", "prism", "grav", "disc"]

var controls_enabled := true
var put_away := false
var current_weapon := ""
var model: Humanoid
var weapon_models := {}
var hammer_model: Node3D

# Camera
var cam_rig: Node3D
var cam_pitch_node: Node3D
var spring: SpringArm3D
var camera: Camera3D
var yaw := 0.0
var pitch := -0.15
var _shake := 0.0              # set directly by a few scenes: turned into trauma
var _trauma := 0.0
var _noise := FastNoiseLite.new()
var _noise_t := 0.0
var _cam_holder: Node3D
var _kick := Vector2.ZERO      # camera recoil in degrees: up, sideways
var _kick_v := Vector2.ZERO
var _fov_add := 0.0
var _fov_punch := 0.0
var _look_ahead := Vector3.ZERO
var _notice_t := 0.0
var _dip := 0.0
var _dip_v := 0.0
var _cam_target := Vector3.ZERO
var _side_k := 1.0
var _aside := false
var _aside_n := 0
var _solid := 1.0
var _thin: Array = []
var _side_t := 0.0

# Movement state
var _coyote := 0.0
var _jump_buffer := 0.0
var _air_jumps := 1
var _dash_t := 0.0
var _dash_cd := 0.0
var _dash_dir := Vector3.ZERO
var _air_dash := true
var _facing := 0.0
var _last_facing := 0.0
var _face_aim_t := 0.0
var swimming := false
var wind := Vector3.ZERO         # the stream of air an open glider is in, set afresh every step by a WindStream
var weight := 1.0                # less than 1 inside a FloatField, which sets it afresh every step
var _launch_t := 0.0
var _pad_brake := 0.0
var _skid_in := 0.0

# Weight: shoves and lunges are kept apart from steering so that they are not cancelled at once
var _impulse := Vector3.ZERO
var _lunge_t := 0.0
var _lunge_v := Vector3.ZERO
var _jump_cut_ok := false
var _was_floor := true
var _fall_v := 0.0
var _pos_a := Vector3.ZERO
var _pos_b := Vector3.ZERO
var _apex_t := 0.0
var _fell := false

# Combat state
var _gun_kick := 0.0
var _gun_kick_v := 0.0
var _gun_rot := 0.0
var _gun_rot_v := 0.0
var bloom := 0.0
var _melee_buffer := 0.0
var _trail: MeshInstance3D
var _streaks: MeshInstance3D
var _streak_pts: Array = [[], []]
var sliding := false            # carving along on the boots: hold dodge
var _slide_dir := Vector3.FORWARD
var _slide_v := 0.0
var _slide_fx := 0.0
var _slide_hit := {}
var slamming := false           # coming down on the hammer: swing it high in the air
var _slam_t := 0.0              # the held breath at the top
var _slam_from := 0.0
var _dodges := 0                # how often he has dodged since the level began
var _carry_t := 0.0             # just leapt out of a slide: the speed carries through the air
var _roll := 0.0
var rush := 0.0                 # 0 to 1, how fast it all feels (drives the streaks at the edge of the screen)
var _trail_pts: Array = []
var _boot_t := 0.0
var heat := 0.0
var overheated := false
var phaser_energy := 100.0
var _fire_cd := 0.0
var _melee_cd := 0.0
var _combo := 0
var _combo_window := 0.0
var _invuln := 0.0
var _since_hurt := 10.0
var _ear_t := 0.0
var _wind_cd := 0.0
var _phaser_tick := 0.0
var _phaser_ramp := 0.0
var _phaser_beam: MeshInstance3D
var prism_charge := 0.0
var _grav_orb: Node3D
var _grav_well: GravWell
var _disc: Node3D
var dead := false

# Lumen Tether (Seren gadget, key G)
const TETHER_SPEED := 30.0
var tether_target: Node3D
var _tether_anchor: Node3D
var _tether_mode := ""
var _tether_t := 0.0
var _tether_cd := 0.0
var _tether_flash_t := 0.0
var _tether_flash_to := Vector3.ZERO
var _tether_beam: MeshInstance3D
var _zip_dir := Vector3.FORWARD
# Pip Uplink (Episode 10)
var uplink_target: Node3D
var _uplink_cd := 0.0

const UPDRAFT_SPEED := 9.0
var gliding := false
# Postmark: a stamped spot that Jax can snap back to
var postmark: Node3D
var postmark_t := 0.0
var postmark_locked := false    # inside a place where nothing can be stamped (recalling out still works)
var in_updraft := false
var _glider: Node3D

# Interaction
var focus: Node = null

# Spark Boots
var rail: GrindRail
var rail_s := 0.0
var rail_v := 0.0             # metres a second along the rail: negative rides it backwards
var _rail_y := 0.0            # height of a hop above the rail
var _rail_vy := 0.0
var _rail_cd := 0.0
var _rail_off: GrindRail
var _rail_hop := {}           # a leap across to another rail: {to, s, dir, from, t}
var _rail_fx := 0.0
var _look_t := 10.0           # seconds since the camera was last moved by hand

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.5
	floor_constant_speed = true
	_noise.frequency = 1.0
	floor_max_angle = deg_to_rad(50)
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.8
	shape.shape = cap
	shape.position.y = 0.9
	add_child(shape)
	_build_model()
	_build_camera()
	_facing = rotation.y
	yaw = rotation.y + PI
	rotation = Vector3.ZERO
	model.rotation.y = _facing
	for w in Game.weapons:
		if w != "hammer":
			current_weapon = w
	if Game.weapons.has("blaster"):
		current_weapon = "blaster"
	_update_weapon_visibility()
	Game.level_up.connect(func(_l: int) -> void:
		if not dead:
			FX.uplift(self, Color(1.0, 0.82, 0.35)))

func _build_model() -> void:
	model = Humanoid.new()
	add_child(model)
	model.build({"hero": true, "glow": true, "backpack": true, "gauntlet": true})
	model.set_boot_glow(false)
	model.stepped.connect(_on_step)
	Wade.add_to(self)
	for id in GUNS:
		var w: Node3D
		match id:
			"blaster": w = Gear.blaster()
			"crossbow": w = Gear.crossbow()
			"phaser": w = Gear.phaser()
			"scattergun": w = Gear.scattergun()
			"arc": w = Gear.arc_caster()
			"seeker": w = Gear.seeker_pod()
			"frost": w = Gear.frost_lance()
			"prism": w = Gear.prism_cannon()
			"grav": w = Gear.grav_sling()
			"disc": w = Gear.ricochet_disc()
		model.hand_r.add_child(w)
		w.rotation_degrees = Vector3(90, 0, 0)
		w.position = Vector3(0, -0.02, 0.02)
		w.set_meta("rest", w.position)
		w.visible = false
		weapon_models[id] = w
	hammer_model = Gear.hammer()
	model.torso.add_child(hammer_model)
	_stow_hammer()
	_phaser_beam = Build.cyl(self, 0.05, 1.0, Build.glow(Color(0.45, 0.85, 1.0), 5.0))
	_phaser_beam.top_level = true
	_phaser_beam.visible = false
	_phaser_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tether_beam = Build.cyl(self, 0.035, 1.0, Build.glow(Color(0.45, 1.0, 0.85), 4.0))
	_tether_beam.top_level = true
	_tether_beam.visible = false
	_tether_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_build_glider()
	_trail = MeshInstance3D.new()
	_trail.mesh = ImmediateMesh.new()
	_trail.top_level = true
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	tm.vertex_color_use_as_albedo = true
	_trail.material_override = tm
	add_child(_trail)
	_streaks = MeshInstance3D.new()
	_streaks.mesh = ImmediateMesh.new()
	_streaks.top_level = true
	_streaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_streaks.material_override = tm
	add_child(_streaks)
	_pos_a = global_position
	_pos_b = global_position

func _build_glider() -> void:
	## The Gust Glider (tools/blender/jax.py -> assets/models/glider.glb): a bat-winged glider that unfolds from
	## Jax's backpack, a brass spar out to each wrist and a fan of ribs with orange membrane between them.
	_glider = (load("res://assets/models/glider.glb") as PackedScene).instantiate()
	model.torso.add_child(_glider)
	var mats := {
		"cloth": Build.plain(Color(0.95, 0.5, 0.15), 0.75).duplicate(),
		"cloth2": Build.plain(Color(0.86, 0.38, 0.1), 0.75).duplicate(),
		"brass": Build.mat(Color(0.7, 0.52, 0.28), 0.32, 0.85),
		"cyan": Build.glow(Color(0.3, 0.95, 1.0), 2.5),
	}
	for k in ["cloth", "cloth2"]:
		(mats[k] as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	for mi in _glider.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i)
			if src and mats.has(src.resource_name):
				m.set_surface_override_material(i, mats[src.resource_name])
	_glider.visible = false

func glide_fall_speed() -> float:
	return 2.6 - 0.4 * Game.upgrades.get("glider", 0)

func glide_speed() -> float:
	return 9.0 + 1.5 * Game.upgrades.get("glider", 0)

## How strongly an updraft is lifting Jax right now: 0 outside every column, fading to 0 at a column's top.
func updraft_lift() -> float:
	var p := global_position
	var best := 0.0
	for n in get_tree().get_nodes_in_group("updraft"):
		if not n.get("active"):
			continue
		var c: Vector3 = (n as Node3D).global_position
		var r: float = n.get("radius")
		if Vector2(p.x - c.x, p.z - c.z).length() > r:
			continue
		var top: float = c.y + float(n.get("height"))
		if p.y < c.y - 2.0 or p.y > top + 1.0:
			continue
		best = maxf(best, clampf((top - p.y) / 4.0, 0.0, 1.0))
	return best

func _stow_hammer() -> void:
	if hammer_model.get_parent() != model.torso:
		hammer_model.reparent(model.torso, false)
	hammer_model.position = Vector3(0.3, 0.05, -0.38)
	hammer_model.rotation_degrees = Vector3(0, 0, 150)
	hammer_model.visible = Game.weapons.has("hammer")
	if weapon_models.has(current_weapon):
		weapon_models[current_weapon].visible = true

func _draw_hammer() -> void:
	hammer_model.reparent(model.hand_r, false)
	hammer_model.position = Vector3(0, 0, 0)
	hammer_model.rotation_degrees = Vector3(90, 0, 0)
	hammer_model.visible = true
	if weapon_models.has(current_weapon):
		weapon_models[current_weapon].visible = false

func _build_camera() -> void:
	cam_rig = Node3D.new()
	cam_rig.top_level = true
	add_child(cam_rig)
	cam_pitch_node = Node3D.new()
	cam_rig.add_child(cam_pitch_node)
	spring = SpringArm3D.new()
	spring.spring_length = 4.4
	spring.collision_mask = 1
	spring.margin = 0.3
	var probe := SphereShape3D.new()
	probe.radius = 0.25
	spring.shape = probe
	spring.add_excluded_object(get_rid())
	cam_pitch_node.add_child(spring)
	spring.position = Vector3(0.65, 0, 0)
	_cam_holder = Node3D.new()
	spring.add_child(_cam_holder)
	camera = Camera3D.new()
	camera.fov = Game.fov
	camera.far = 900.0
	_cam_holder.add_child(camera)
	camera.current = true
	_cam_target = global_position + Vector3(0, 1.65, 0)
	cam_rig.global_position = _cam_target

const UNSEEN := 1 << 17          # drawn for shadows and mirrors, not for the camera behind him

## With his back to a wall the camera is almost inside his head. He is left out of the picture then, though not out of the light:
## his shadow stays.
func _stand_aside(seen: Vector3, delta: float) -> void:
	var d := camera.global_position.distance_to(seen + Vector3(0, 1.0 if sliding else 1.6, 0))
	# On the way there he thins out
	var want := clampf((d - 1.4) / 0.75, 0.12, 1.0) if get_viewport().get_camera_3d() == camera else 1.0
	if want < 1.0 or _solid < 1.0:
		_solid = move_toward(_solid, want, delta * 4.0)
		if _thin.is_empty() or Engine.get_process_frames() % 12 == 0:
			_thin = model.find_children("*", "MeshInstance3D", true, false)
		for m in _thin:
			if is_instance_valid(m):
				m.set_instance_shader_parameter("fx_tint", Color(1.0, 1.0, 1.0, _solid))
		if _solid >= 1.0:
			_thin.clear()
	if d < (1.75 if _aside else 1.5):
		if not _aside:
			camera.cull_mask &= ~UNSEEN
		_aside = true
		if Engine.get_process_frames() % 12 == 0 or _aside_n == 0:
			_aside_n = 1
			for m: VisualInstance3D in model.find_children("*", "VisualInstance3D", true, false):
				if m.layers == 1:
					m.layers = UNSEEN
	elif _aside:
		_aside = false
		_aside_n = 0
		for m: VisualInstance3D in model.find_children("*", "VisualInstance3D", true, false):
			if m.layers == UNSEEN:
				m.layers = 1

## How far to the side the camera stands: over his right shoulder, unless the corner of something would come between them, and then
## straight behind him or over the other one.
func _shoulder(side: float, delta: float) -> float:
	_side_t -= delta
	if _side_t > 0.0:
		return side * _side_k
	_side_t = 0.12
	var space := get_world_3d().direct_space_state
	var head := cam_rig.global_position
	var back := cam_pitch_node.global_basis.z * maxf(spring.get_hit_length(), 1.0)
	for k: float in [1.0, 0.0, -1.0]:
		var ray := PhysicsRayQueryParameters3D.create(head, head + cam_rig.global_basis.x * side * k + back, 1, [get_rid()])
		if space.intersect_ray(ray).is_empty():
			if k < _side_k or k == 0.0:
				_side_t = 0.45             # in no hurry to go back
			_side_k = k
			return side * k
	_side_k = 0.0
	return 0.0

func snap_camera_behind() -> void:
	yaw = _facing + PI
	pitch = -0.15

# ------------------------------------------------------------------ input
func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled or dead:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens := 0.0025 * Game.mouse_sensitivity * (0.6 if Input.is_action_pressed("aim") else 1.0)
		_look_t = 0.0
		yaw -= event.relative.x * sens
		pitch -= event.relative.y * sens * (-1.0 if Game.invert_y else 1.0)
		pitch = clamp(pitch, -1.25, 0.9)
	if event.is_action_pressed("weapon_1"):
		equip("blaster")
	elif event.is_action_pressed("weapon_2"):
		equip("crossbow")
	elif event.is_action_pressed("weapon_3"):
		equip("phaser")
	elif event.is_action_pressed("weapon_4"):
		equip("scattergun")
	elif event.is_action_pressed("weapon_5"):
		equip("arc")
	elif event.is_action_pressed("weapon_6"):
		equip("seeker")
	elif event.is_action_pressed("weapon_7"):
		equip("frost")
	elif event.is_action_pressed("weapon_8"):
		equip("prism")
	elif event.is_action_pressed("weapon_9"):
		equip("grav")
	elif event.is_action_pressed("weapon_10"):
		equip("disc")
	elif event.is_action_pressed("weapon_next"):
		_cycle_weapon(1)
	elif event.is_action_pressed("weapon_prev"):
		_cycle_weapon(-1)

func guns() -> Array:
	var list := []
	for w in GUNS:
		if Game.weapons.has(w):
			list.append(w)
	return list

## What he carries goes away while he talks to somebody face to face.
func put_weapon_away(away: bool) -> void:
	put_away = away
	_update_weapon_visibility()

func _cycle_weapon(dir: int) -> void:
	var list := guns()
	if list.is_empty():
		return
	var i := list.find(current_weapon)
	equip(list[(i + dir + list.size()) % list.size()])

func equip(id: String) -> void:
	if not Game.weapons.has(id) or id == current_weapon:
		return
	current_weapon = id
	_fire_cd = 0.2
	prism_charge = 0.0
	Sfx.play("wpn_switch", -8.0)
	_update_weapon_visibility()

func _update_weapon_visibility() -> void:
	for id in weapon_models:
		weapon_models[id].visible = id == current_weapon and not put_away
	model.hold = weapon_models[current_weapon].get_node_or_null("Hold") if weapon_models.has(current_weapon) else null
	if hammer_model:
		hammer_model.visible = Game.weapons.has("hammer")

# ------------------------------------------------------------------ main loop
func _physics_process(delta: float) -> void:
	model.position = Vector3.ZERO
	_step(delta)
	_pos_a = _pos_b
	_pos_b = global_position
	if _pos_a.distance_to(_pos_b) > 3.0:
		_pos_a = _pos_b

func _step(delta: float) -> void:
	_timers(delta)
	var input := Vector2.ZERO
	if controls_enabled and not dead:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		_gamepad_look(delta)
	var cam_basis := Basis(Vector3.UP, yaw)
	var wish := cam_basis * Vector3(input.x, 0, input.y)
	if wish.length() > 1.0:
		wish = wish.normalized()
	var aiming := controls_enabled and not dead and Input.is_action_pressed("aim") and current_weapon != ""
	var firing := controls_enabled and not dead and Input.is_action_pressed("fire") and current_weapon != ""
	var sprinting := controls_enabled and Input.is_action_pressed("sprint") and not aiming and input.y < 0.3
	swimming = global_position.y < Terrain.water_level - 1.0
	_update_tether_beam(delta)
	if Game.flags.has("tether"):
		if controls_enabled and not dead:
			_scan_tether()
		else:
			tether_target = null
	if Game.flags.has("uplink"):
		if controls_enabled and not dead:
			_scan_uplink()
			if Input.is_action_just_pressed("uplink"):
				_uplink_fire()
		else:
			uplink_target = null
	if Game.flags.has("postmark"):
		_postmark_step(delta)
	if _tether_mode != "":
		_tether_move(delta)
		return
	if rail != null or not _rail_hop.is_empty():
		_rail_move(delta, input, sprinting, aiming, firing)
		return
	if controls_enabled and not dead and Input.is_action_just_pressed("tether") and Game.flags.has("tether"):
		_tether_fire()
		if _tether_mode != "":
			return

	var speed := WALK_SPEED
	if swimming:
		speed = SWIM_SPEED
	elif aiming:
		speed = AIM_SPEED
	elif sprinting:
		speed = SPRINT_SPEED
	if not swimming:
		speed *= 1.0 + 0.05 * Mastery.rank("feet")

	# Gravity, jumping, swimming
	if is_on_floor():
		_coyote = 0.12
		_air_jumps = 1 + Mastery.rank("triple")
		_air_dash = true
	if swimming:
		var depth := (Terrain.water_level - 0.9) - global_position.y
		velocity.y = lerp(velocity.y, clamp(depth * 4.0, -2.0, 3.0), 0.1)
	elif _dash_t <= 0.0:
		# Snappy arcs: a little hang at the top, a quicker fall, and a short hop if jump is let go early
		var g := GRAVITY
		if _launch_t <= 0.0 and not gliding and not is_on_floor():
			if velocity.y > 1.8:
				g = 24.0 * (1.9 if _jump_cut_ok and not Input.is_action_pressed("jump") else 1.0)
			elif velocity.y > -1.8:
				g = 13.0
			else:
				g = 31.0
		velocity.y = maxf(velocity.y - g * weight * delta, -30.0 * weight)
		weight = 1.0
	if slamming:
		_slam_step(delta)
	if controls_enabled and not dead and Input.is_action_just_pressed("jump"):
		_jump_buffer = 0.14
	if _jump_buffer > 0.0:
		if _coyote > 0.0 or swimming:
			velocity.y = JUMP_VELOCITY
			if sliding:
				velocity.y *= 1.12
				_carry_t = 1.1
				_fov_punch = 5.0
				model.flip_t = 0.0
				_boots(2.0, 0.5)
				_end_slide()
			_coyote = 0.0
			_jump_buffer = 0.0
			_jump_cut_ok = true
			_was_floor = false
			Sfx.play("jump", -4.0)
			FX.dust(global_position, 4, 0.4)
		elif _air_jumps > 0 and _launch_t < 0.15:
			velocity.y = DOUBLE_JUMP_VELOCITY
			_air_jumps -= 1
			_jump_buffer = 0.0
			if not Game.flags.has("slam_hint") and Game.weapons.has("hammer") and _nearest_enemy(12.0) != null:
				Game.flags["slam_hint"] = true
				Game.notify.emit("Swing the hammer up here (%s) to come down on them with a slam." % UI.key("melee"), Color(1.0, 0.8, 0.35))
			_launch_t = 0.0
			_jump_cut_ok = true
			model._air_t = 0.0
			model.flip_t = 0.0
			_fov_punch = 2.5
			FX.dust(global_position, 6, 0.45, Color(0.6, 0.95, 1.0, 0.5), 2.5)
			var redirect := Vector3(velocity.x, 0, velocity.z).lerp(wish * speed, 0.6 if wish.length() > 0.1 else 0.0)
			velocity.x = redirect.x
			velocity.z = redirect.z
			Sfx.play("boost", -2.0)
			FX.ring(global_position + Vector3.UP * 0.1, Color(0.3, 0.95, 1.0), 1.6, 0.35)
			_boots(1.0, 0.35)

	_apex_t = _apex_t + delta if not is_on_floor() and velocity.y < 0.5 else 0.0
	# Gust Glider: hold jump while falling; an updraft carries an open glider up
	var was_gliding := gliding
	gliding = false
	in_updraft = false
	if Game.flags.has("glider") and controls_enabled and not dead and not swimming and not is_on_floor() and _dash_t <= 0.0 and _launch_t <= 0.0 and Input.is_action_pressed("jump") and (was_gliding or (velocity.y < 0.5 and (_apex_t > 0.12 or Input.is_action_just_pressed("jump")))):
		gliding = true
	if gliding:
		var lift := updraft_lift()
		in_updraft = lift > 0.0
		if in_updraft:
			velocity.y = move_toward(velocity.y, UPDRAFT_SPEED * lift, 34.0 * delta)
		else:
			velocity.y = maxf(velocity.y, -glide_fall_speed())
		if not was_gliding:
			Sfx.play("boost", -8.0, 0.7)
	if gliding and not _glider.visible:
		_glider.scale = Vector3(0.15, 0.6, 0.6)
		var tw := create_tween()
		tw.tween_property(_glider, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_glider.visible = gliding
	model.gliding = gliding

	# Dodge
	if controls_enabled and not dead and Input.is_action_just_pressed("dodge") and _dash_cd <= 0.0 and _launch_t < 0.15 and (is_on_floor() or _air_dash):
		_dash_dir = wish.normalized() if wish.length() > 0.1 else Basis(Vector3.UP, _facing) * Vector3(0, 0, 1)
		_dash_t = DASH_TIME
		_dash_cd = 0.65 * (1.0 - 0.15 * Mastery.rank("dodge"))
		_invuln = max(_invuln, DASH_TIME + 0.05)
		if not is_on_floor():
			_air_dash = false
			velocity.y = 1.5
		_launch_t = 0.0
		_fov_punch = 7.0
		Sfx.play("jax_dash", -3.0)
		FX.dust(global_position, 6, 0.5)
		Feel.rumble(0.3, 0.1, 0.12)
		_boots(2.0, 0.3)
		_dodges += 1
		if _dodges == 4 and not Game.flags.has("slide_hint"):
			Game.notify.emit("Try keeping dodge (%s) held on the ground: Jax slides on his boots." % UI.key("dodge"), Color(0.4, 0.95, 1.0))

	# Horizontal movement
	var hv := Vector3(velocity.x, 0, velocity.z)
	_slide_step(delta, hv, wish)
	if _launch_t > 0.0:
		pass  # jump pad flight keeps its launch arc
	elif _dash_t > 0.0:
		var dk := 1.0 - clampf(_dash_t / DASH_TIME, 0.0, 1.0)
		hv = _dash_dir * lerpf(DASH_START, DASH_END, dk * dk)
		velocity.y = max(velocity.y, 0.0) if not is_on_floor() else velocity.y
	elif sliding:
		hv = _slide_dir * _slide_v
	elif slamming:
		hv = hv.move_toward(wish * 7.0, 60.0 * delta)
	else:
		var target := wish * speed
		if gliding:
			target = wish * glide_speed()
			hv = hv.lerp(target, clampf((3.5 if wish.length() > 0.05 else 0.4) * delta, 0.0, 1.0))
		else:
			var a := 55.0
			if not is_on_floor() and not swimming:
				a = 26.0 if wish.length() > 0.05 else (60.0 if _pad_brake > 0.0 else 14.0)
				if _carry_t > 0.0 and hv.length() > speed and hv.dot(wish) > -0.1:
					a = 5.0
			elif hv.length() > speed + 0.5:
				a = 260.0 if _pad_brake > 0.0 or hv.length() > 20.0 else 32.0
			elif wish.length() < 0.05:
				a = 70.0
			elif hv.dot(wish) < 0.0:
				a = 95.0
				if hv.length() > 7.0:
					FX.dust(global_position, 3, 0.45)
			hv = hv.move_toward(target, a * delta)
			_skid_in -= delta
			if is_on_floor() and not swimming and wish.length() < 0.05 and model.speed > 6.2 and hv.length() < model.speed - 0.3 and _skid_in <= 0.0:
				_skid_in = 0.6
				model.skid()
				_tread(-8.0)
				get_tree().create_timer(0.09, false).timeout.connect(_tread.bind(-11.0))
				FX.dust(global_position + Basis(Vector3.UP, _facing) * Vector3(0, 0.05, 0.3), 4, 0.4)
	if wind != Vector3.ZERO:
		if gliding:
			hv = hv.move_toward(Vector3(wind.x, 0, wind.z) + wish * 5.0, 45.0 * delta)
			velocity.y = move_toward(velocity.y, wind.y, 70.0 * delta)
		wind = Vector3.ZERO
	_lunge_t -= delta
	if _lunge_t > 0.0 and _launch_t <= 0.0:
		var ahead := global_position + _lunge_v.normalized() * 1.2
		if not is_on_floor() or Terrain.height_at(ahead.x, ahead.z) > global_position.y - 2.5:
			hv = _lunge_v
	velocity.x = hv.x + _impulse.x
	velocity.z = hv.z + _impulse.z
	_fall_v = -velocity.y
	move_and_slide()
	var got := get_real_velocity()
	if Vector2(velocity.x, velocity.z).length() > 2.0 + 2.0 * Vector2(got.x, got.z).length():
		RockSolids.let_out(self)
	velocity.x -= _impulse.x
	velocity.z -= _impulse.z
	_impulse = _impulse.move_toward(Vector3.ZERO, (26.0 if is_on_floor() else 9.0) * delta)
	if slamming and is_on_floor():
		_slam_land()
	_check_landing()
	if (GrindRail.free_ones > 0 or Game.flags.has("rail_boots")) and not is_on_floor() and _launch_t < 0.4:
		_rail_catch()

	# Facing
	if aiming or firing or _face_aim_t > 0.0:
		_facing = lerp_angle(_facing, yaw + PI, clamp(18.0 * delta, 0.0, 1.0))
	elif hv.length() > 0.5:
		_facing = lerp_angle(_facing, atan2(hv.x, hv.z), clamp((16.0 if is_on_floor() else 8.0) * delta, 0.0, 1.0))
	model.rotation.y = _facing

	# Animation
	var fwd_now := Basis(Vector3.UP, _facing) * Vector3(0, 0, 1)
	model.backwards = hv.length() > 1.0 and fwd_now.dot(hv.normalized()) < -0.35
	var turn := wrapf(_facing - _last_facing, -PI, PI) / maxf(delta, 0.001)
	_last_facing = _facing
	model.lean = lerpf(model.lean, clampf(turn * 0.035, -0.2, 0.2) * clampf(hv.length() / 8.0, 0.0, 1.0), clampf(delta * 9.0, 0.0, 1.0))
	model.pitch_lean = lerpf(model.pitch_lean, clampf((hv.length() - model.speed) / maxf(delta, 0.001) * 0.0028, -0.14, 0.14), clampf(delta * 9.0, 0.0, 1.0))
	model.speed = hv.length()
	_notice(delta)
	model.slamming = slamming
	model.sliding = sliding or (_dash_t > 0.0 and is_on_floor())
	model.grounded = is_on_floor() or swimming
	model.plants = not swimming
	model.aiming = (aiming or firing or _face_aim_t > 0.0) and current_weapon != "" and _melee_cd <= 0.15
	model.aim_pitch = pitch + 0.15

	if controls_enabled and not dead:
		_combat(delta, firing)
		_find_focus()
		if Input.is_action_just_pressed("interact") and focus != null:
			focus.interact()
	else:
		_phaser_beam.visible = false
		prism_charge = 0.0
	if global_position.y < -40.0:
		if not _fell:
			_fell = true
			take_damage(25.0, global_position, "fall")
			died.emit()
	else:
		_fell = false

## The power slide: keep dodge held after a dash (or while landing at speed) and Jax carves along on his boots. He steers with
## the stick, picks up speed downhill, bowls robots over, and a jump out of it carries all that speed.
func _slide_step(delta: float, hv: Vector3, wish: Vector3) -> void:
	_carry_t = maxf(0.0, _carry_t - delta) if not is_on_floor() or velocity.y > 1.0 else 0.0
	var held := controls_enabled and not dead and Input.is_action_pressed("dodge") and not swimming and _launch_t <= 0.0
	if not sliding:
		if held and is_on_floor() and _dash_t <= 0.0 and ((_dash_t > -0.07 and _dash_dir != Vector3.ZERO) or (not _was_floor and hv.length() > 8.0)):
			sliding = true
			_slide_dir = hv.normalized() if hv.length() > 3.0 else _dash_dir
			_slide_v = maxf(hv.length(), 14.5)
			_slide_hit.clear()
			_boots(2.2, 0.4)
			if not Game.flags.has("slide_hint"):
				Game.flags["slide_hint"] = true
				Game.notify.emit("Power slide! Keep dodge held to carve, and jump out of it to leap further.", Color(0.4, 0.95, 1.0))
		return
	if not held or (not is_on_floor() and _coyote <= 0.0) or _slide_v < 6.5:
		_end_slide()
		return
	var n := get_floor_normal() if is_on_floor() else Vector3.UP
	var hill := Vector3(n.x, 0, n.z).dot(_slide_dir)
	_slide_v = clampf(_slide_v + (hill * 34.0 - 3.0) * delta, 0.0, 25.0)
	if wish.length() > 0.1:
		var to := wish.normalized()
		var turn := clampf(_slide_dir.signed_angle_to(to, Vector3.UP), -2.7 * delta, 2.7 * delta)
		_slide_dir = _slide_dir.rotated(Vector3.UP, turn).normalized()
		_roll = lerpf(_roll, clampf(turn / maxf(delta, 0.001) / 2.7, -1.0, 1.0), clampf(delta * 7.0, 0.0, 1.0))
	# A wall takes the speed out of it
	if is_on_wall() and get_wall_normal().dot(_slide_dir) < -0.6:
		_slide_v *= 0.4
		add_trauma(0.25)
	_boots(1.6, 0.15)
	_slide_fx -= delta
	if _slide_fx <= 0.0:
		_slide_fx = 0.05
		for g in model.boot_glow:
			FX.sparks(g.global_position + Vector3.UP * 0.05, Color(0.35, 0.95, 1.0), 2, 3.5 + _slide_v * 0.12)
		FX.dust(global_position - _slide_dir * 0.5, 1, 0.45)
	for e in get_tree().get_nodes_in_group("enemy"):
		if _slide_hit.has(e) or e.global_position.distance_to(global_position) > 2.0:
			continue
		_slide_hit[e] = true
		e.take_damage(16.0 * Game.damage_multiplier(), global_position - _slide_dir, "hammer")
		FX.sparks(e.global_position + Vector3.UP * 0.6, Color(1.0, 0.85, 0.4), 10, 6.0)
		Sfx.play_at("clang", e.global_position, -3.0)
		Feel.hitstop(0.05)
		add_trauma(0.25)

func _end_slide() -> void:
	if sliding:
		sliding = false
		_dash_cd = maxf(_dash_cd, 0.35)
		_dash_dir = Vector3.ZERO

## He looks at people he comes close to, as anybody would.
func _notice(delta: float) -> void:
	_notice_t -= delta
	if _notice_t > 0.0 or NPC.speaker:
		return
	_notice_t = 0.35
	var near := 5.0
	model.watching = null
	for n: Node3D in get_tree().get_nodes_in_group("npc"):
		var d := n.global_position.distance_to(global_position)
		if d < near and n.is_visible_in_tree() and n.get("model") is Humanoid:
			near = d
			model.watching = n.model

func _gamepad_look(delta: float) -> void:
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if look.length() > 0.0:
		_look_t = 0.0
		yaw -= look.x * 2.8 * delta * Game.mouse_sensitivity
		pitch -= look.y * 2.0 * delta * Game.mouse_sensitivity * (-1.0 if Game.invert_y else 1.0)
		pitch = clamp(pitch, -1.25, 0.9)

func _process(delta: float) -> void:
	# Between physics ticks Jax is drawn where he would be, so fast screens stay smooth
	var seen := _pos_a.lerp(_pos_b, Engine.get_physics_interpolation_fraction())
	if seen.distance_to(global_position) > 1.5:
		seen = global_position
	model.position = seen - global_position
	RenderingServer.global_shader_parameter_set("player_pos", seen)
	var aiming := controls_enabled and Input.is_action_pressed("aim") and current_weapon != ""
	var hv := Vector3(velocity.x, 0, velocity.z)
	_look_ahead = _look_ahead.lerp(Vector3.ZERO if aiming else (hv * 0.09).limit_length(0.9), clampf(delta * 3.0, 0.0, 1.0))
	var want := seen + Vector3(0, 1.2 if sliding else 1.65, 0) + _look_ahead
	var hk := clampf(delta * 18.0, 0.0, 1.0)
	var dy := absf(want.y - _cam_target.y)
	var vr := 14.0
	if not is_on_floor() and not gliding and _launch_t <= 0.0 and _tether_mode == "":
		vr = 6.0 if dy < 1.2 and velocity.y > -14.0 else 20.0
	_cam_target = Vector3(lerpf(_cam_target.x, want.x, hk), lerpf(_cam_target.y, want.y, clampf(delta * vr, 0.0, 1.0)), lerpf(_cam_target.z, want.z, hk))
	_springs(delta)
	cam_rig.global_position = _cam_target + Vector3(0, _dip, 0)
	cam_rig.rotation = Vector3(0, yaw, 0)
	cam_pitch_node.rotation = Vector3(pitch, 0, 0)
	spring.position.x = lerpf(spring.position.x, _shoulder(0.98 if aiming else 0.6, delta), clampf(delta * 9.0, 0.0, 1.0))
	var arm := 2.9 if aiming else 4.4
	if prism_charge > 0.0:
		arm = lerpf(arm, 2.6, prism_charge * 0.6)
	for b in get_tree().get_nodes_in_group("boss"):
		if b.get("active") and not aiming and b.global_position.distance_to(global_position) < 60.0:
			arm = 5.6
	spring.spring_length = lerpf(spring.spring_length, arm, clampf(delta * (10.0 if arm < spring.spring_length else 5.0), 0.0, 1.0))
	var fast := 0.0
	if _tether_mode == "zip" or _launch_t > 0.0:
		fast = 8.0
	elif sliding:
		fast = 4.0 + _slide_v * 0.25
	elif gliding:
		fast = 4.0
	elif hv.length() > 8.5:
		fast = 5.0
	_fov_add = lerpf(_fov_add, fast, clampf(delta * (8.0 if fast > _fov_add else 3.0), 0.0, 1.0))
	_fov_punch = lerpf(_fov_punch, 0.0, clampf(delta * 7.0, 0.0, 1.0))
	camera.fov = lerpf(camera.fov, Game.fov + minf(_fov_add + _fov_punch, 11.0) - (14.0 if aiming else 0.0) - prism_charge * 5.0,
		clampf(delta * 12.0, 0.0, 1.0))
	# Recoil is a spring, shake is smooth noise driven by trauma squared. Neither moves where shots go.
	if _shake > 0.0:
		add_trauma(_shake * 0.7)
		_shake = 0.0
	_trauma = maxf(0.0, _trauma - 1.5 * delta)
	_noise_t += delta * 24.0
	var s := _trauma * _trauma * Game.shake_scale
	camera.rotation_degrees = Vector3(_kick.x + 1.8 * s * _wobble(0), _kick.y + 1.6 * s * _wobble(1), 2.8 * s * _wobble(2) + _roll * 3.2)
	camera.position = Vector3(0.12 * s * _wobble(3), 0.12 * s * _wobble(4), 0.0)
	_stand_aside(seen, delta)
	_animate_gun(delta)
	_draw_trail()
	_draw_streaks()
	if not sliding:
		_roll = lerpf(_roll, clampf(model.lean * 1.6, -0.35, 0.35), clampf(delta * 6.0, 0.0, 1.0))
	rush = move_toward(rush, clampf((velocity.length() - 11.5) / 13.0, 0.0, 1.0) if controls_enabled else 0.0, delta * 3.0)
	Sfx.loop("slide", "jet_boots", sliding, -7.0, 0.75 + _slide_v * 0.02)
	Sfx.loop("glide", "glider_loop", gliding, -6.0, 0.85 + clampf(velocity.length() * 0.03, 0.0, 0.5))
	Sfx.loop("zip", "jet_boots", _tether_mode == "zip", -8.0, 1.2)

## Recoil and landing springs, worked in small steps so that they behave the same at any frame rate.
func _springs(delta: float) -> void:
	var n := clampi(int(ceil(delta / 0.006)), 1, 24)
	var d := minf(delta, 0.1) / n
	for i in n:
		_dip_v += (-_dip * 190.0 - _dip_v * 22.0) * d
		_dip += _dip_v * d
		_kick_v += (-_kick * 260.0 - _kick_v * 26.0) * d
		_kick += _kick_v * d
		_gun_kick_v += (-_gun_kick * 420.0 - _gun_kick_v * 34.0) * d
		_gun_kick += _gun_kick_v * d
		_gun_rot_v += (-_gun_rot * 420.0 - _gun_rot_v * 34.0) * d
		_gun_rot += _gun_rot_v * d

func _wobble(k: int) -> float:
	return _noise.get_noise_2d(_noise_t, k * 37.0) * 2.0

func add_trauma(amount: float, at := Vector3.INF) -> void:
	if at != Vector3.INF:
		amount *= clampf(1.0 - global_position.distance_to(at) / 40.0, 0.0, 1.0)
	_trauma = minf(1.0, _trauma + amount)
	if amount > 0.12:
		Feel.rumble(amount * 0.5, amount, 0.18)

func shake(amount: float) -> void:
	add_trauma(amount * 0.7)

## Pushes Jax and lets friction, not steering, bring him back.
func shove(v: Vector3) -> void:
	_impulse += Vector3(v.x, 0, v.z)
	if v.y > 0.0:
		velocity.y = maxf(velocity.y, v.y)
		_jump_cut_ok = false

func _boots(strength: float, time: float) -> void:
	model.set_boot_glow(true, strength)
	_boot_t = maxf(_boot_t, time)

## What it is that he walks on: water, wood, metal, stone, sand, snow, grass or dirt.
func _surface() -> String:
	var at := global_position
	if at.y < Water.level_at(at) + 0.2:
		return "water"
	var here := Underfoot.at(at)
	if here != "":
		return here
	if at.y > 500.0:
		return "metal" if at.y > 740.0 else "stone"       # aboard the ship, and in the sorting stations
	if is_on_floor() and get_slide_collision_count() > 0:
		var on := get_last_slide_collision().get_collider() as AnimatableBody3D
		if on and Underfoot.of_body(on) != "":
			return Underfoot.of_body(on)
	if at.y > Terrain.height_at(at.x, at.z) + 0.3:
		return "stone"
	var ground: String = {"verdance": "grass", "haven": "grass", "seren": "grass", "halcyon": "metal", "tessaly": "snow", "solenne": "sand",
		"oriel": "sand", "kaldra": "dirt", "farthing": "grass", "jubilee": "grass"}.get(Game.location, "stone")
	if ground == "grass" and Cliffs.ROCK.has(Game.location):
		var here2 := Vector2(at.x, at.z)
		if Game.location in ["farthing", "jubilee"]:
			# Their squares are cobbled; the lanes between them are earth
			if (Postlands.path_distance(here2) if Game.location == "farthing" else Fairground.path_distance(here2)) < 2.0:
				return "dirt"
			ground = "stone" if float(Cliffs.path_of(Game.location).call(here2)) < 0.5 else "grass"
		elif float(Cliffs.path_of(Game.location).call(here2)) < 2.0:
			return "dirt"
	return ground

func _tread(volume_db: float) -> void:
	var what := _surface()
	if what == "wood":
		# A board gives a dull thump, and a knock
		Sfx.play("foot_dirt", volume_db + 1.0, 1.25)
		Sfx.play("foot_stone", volume_db - 9.0, 0.5)
	else:
		Sfx.play("foot_" + what, volume_db)

func _on_step(run: float) -> void:
	if not is_on_floor() or _dash_t > 0.0:
		return
	_tread(lerpf(-15.0, -9.0, run))
	if run > 0.8:
		FX.dust(global_position, 1, 0.3, Color(0.75, 0.7, 0.62, 0.3), 0.6)

func _check_landing() -> void:
	var on := is_on_floor()
	if on and not _was_floor and _fall_v > 4.0:
		_jump_cut_ok = false
		_tread(-6.0)
		if _fall_v > 10.0:
			Sfx.play("land_soft" if _fall_v < 17.0 else "land_hard", -6.0)
			FX.dust(global_position, 8, 0.6, Color(0.75, 0.7, 0.62, 0.5), 2.6)
			_dip_v -= clampf(_fall_v * 0.14, 1.0, 4.0)
			Feel.rumble(0.25, 0.2, 0.1)
		if _fall_v > 18.0:
			add_trauma(0.3)
	_was_floor = on

## What each gun does to the hand and the eye when it goes off.
const RECOIL := {   # gun back (m), barrel up (deg), camera up (deg), camera sideways (deg), trauma, reticle bloom, muzzle size
	"blaster": [0.05, 6.0, 0.28, 0.12, 0.0, 0.22, 0.24], "crossbow": [0.1, 10.0, 1.3, 0.1, 0.12, 1.0, 0.0], "scattergun": [0.17, 20.0, 3.0, 0.5, 0.3, 1.0, 0.6],
	"arc": [0.06, 5.0, 0.6, 0.6, 0.08, 0.7, 0.35], "seeker": [0.05, 7.0, 0.5, 0.3, 0.06, 0.5, 0.35], "frost": [0.025, 2.0, 0.1, 0.06, 0.0, 0.15, 0.2],
	"prism": [0.18, 14.0, 2.6, 0.2, 0.3, 1.0, 0.6], "grav": [0.12, 12.0, 1.6, 0.2, 0.15, 1.0, 0.5], "disc": [0.08, -10.0, 0.5, 0.8, 0.0, 0.6, 0.0],
}

func _recoil(id: String, scale := 1.0) -> void:
	var r: Array = RECOIL[id]
	_gun_kick_v += r[0] * 55.0 * scale
	_gun_rot_v += r[1] * 55.0 * scale
	_kick_v += Vector2(r[2], randf_range(-r[3], r[3])) * 42.0 * scale
	if r[4] > 0.0:
		add_trauma(r[4] * scale)
	bloom = minf(1.0, bloom + r[5])
	if r[6] > 0.0 and weapon_models.has(id):
		FX.muzzle(weapon_models[id].get_node("Muzzle"), Gear.INFO[id]["color"], r[6] * lerpf(0.6, 1.0, scale))
	Feel.rumble(0.12 + r[0], r[0] * 3.0, 0.08)

func _animate_gun(delta: float) -> void:
	bloom = move_toward(bloom, 0.0, delta * 3.5)
	model.arm_kick = clampf(_gun_rot * 0.6, 0.0, 16.0)
	var w: Node3D = weapon_models.get(current_weapon)
	if w:
		var hot := 0.004 * clampf((heat - 60.0) / 40.0, 0.0,
			1.0) if current_weapon == "blaster" else (0.006 * prism_charge if current_weapon == "prism" else 0.0)
		w.rotation_degrees = Vector3(90.0 - _gun_rot, 0, 0)
		w.position = (w.get_meta("rest") as Vector3) + Vector3(randf_range(-hot, hot), _gun_kick, randf_range(-hot, hot))

## The bright ribbon behind the hammer while it swings.
func _draw_trail() -> void:
	var im := _trail.mesh as ImmediateMesh
	im.clear_surfaces()
	if model._attack_t >= 0.0 and hammer_model.get_parent() == model.hand_r:
		_trail_pts.append([hammer_model.to_global(Vector3(0, 0.4, 0)), hammer_model.to_global(Vector3(0, 0.85, 0))])
		if _trail_pts.size() > 12:
			_trail_pts.pop_front()
	elif not _trail_pts.is_empty():
		_trail_pts.pop_front()
	if _trail_pts.size() < 2:
		return
	_trail.global_transform = Transform3D.IDENTITY
	var c := Color(1.0, 0.7, 0.25) if _combo < 2 else Color(1.0, 0.45, 0.2)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _trail_pts.size():
		var a := float(i) / (_trail_pts.size() - 1)
		im.surface_set_color(Color(c, a * a * 0.25))
		im.surface_add_vertex(_trail_pts[i][0])
		im.surface_set_color(Color(c.lightened(0.3), a * a * 0.9))
		im.surface_add_vertex(_trail_pts[i][1])
	im.surface_end()

## Ribbons of light that trail from both boots when he slides, dashes, leaps or sprints.
func _draw_streaks() -> void:
	var im := _streaks.mesh as ImmediateMesh
	im.clear_surfaces()
	var power := 0.0
	if sliding or _dash_t > 0.0 or _carry_t > 0.0:
		power = 1.0
	elif velocity.length() > 9.0 and not gliding:
		power = 0.45
	_streaks.global_transform = Transform3D.IDENTITY
	for k in mini(2, model.boot_glow.size()):
		var pts: Array = _streak_pts[k]
		if power > 0.0:
			pts.append([model.boot_glow[k].global_position, power])
			if pts.size() > 22:
				pts.pop_front()
		elif not pts.is_empty():
			pts.pop_front()
			if not pts.is_empty():
				pts.pop_front()
		if pts.size() < 3:
			continue
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in pts.size():
			var a := float(i) / (pts.size() - 1)
			var w := camera.global_basis.x * (0.02 + 0.085 * a)
			im.surface_set_color(Color(0.2, 0.75, 1.0, a * a * 0.55 * pts[i][1]))
			im.surface_add_vertex(pts[i][0] - w)
			im.surface_set_color(Color(0.65, 1.0, 1.0, a * a * 0.8 * pts[i][1]))
			im.surface_add_vertex(pts[i][0] + w)
		im.surface_end()

func _timers(delta: float) -> void:
	_coyote -= delta
	_jump_buffer -= delta
	_dash_t -= delta
	_dash_cd -= delta
	_fire_cd -= delta
	_melee_cd -= delta
	_combo_window -= delta
	_invuln -= delta
	_face_aim_t -= delta
	if _launch_t > 0.0:
		_pad_brake = 0.6      # come down where the pad aimed, not past it
	_launch_t -= delta
	_pad_brake -= delta
	_melee_buffer -= delta
	if _melee_buffer > 0.0 and _melee_cd <= 0.0:
		_melee_buffer = 0.0
		_melee()
	if _boot_t > 0.0:
		_boot_t -= delta
		if _boot_t <= 0.0:
			model.set_boot_glow(false)
	_tether_cd -= delta
	_uplink_cd -= delta
	_since_hurt += delta
	_ear_t -= delta
	if _ear_t <= 0.0:
		_ear_t = 0.12
		Fire.hear(global_position)
	_wind_cd -= delta
	_rail_cd -= delta
	_look_t += delta
	heat = max(0.0, heat - delta * (55.0 if overheated else 38.0))
	if overheated and heat <= 0.0:
		overheated = false
	if not (Input.is_action_pressed("fire") and current_weapon == "phaser"):
		phaser_energy = min(100.0, phaser_energy + delta * 22.0)
	if _since_hurt > 5.0 - 1.25 * Mastery.rank("medic") and Game.health < Game.max_health and not dead:
		Game.health = min(Game.max_health, Game.health + delta * (5.0 + 4.0 * Mastery.rank("medic")) * maxf(1.0, Game.max_health / 130.0))
		Game.stats_changed.emit()

# ------------------------------------------------------------------ combat
func aim_point() -> Vector3:
	var from := _cam_holder.global_position
	var dir := -_cam_holder.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 250.0)
	q.exclude = [get_rid()]
	q.collision_mask = 1 | 4 | 8
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		# Ignore hits between the camera and the player
		if (hit.position - from).length() > spring.get_hit_length() + 0.5:
			return hit.position
	return from + dir * 250.0

func muzzle_position() -> Vector3:
	var w: Node3D = weapon_models.get(current_weapon)
	if w == null:
		return global_position + Vector3(0, 1.4, 0)
	var tip: Vector3 = w.get_node("Muzzle").global_position
	var chest := global_position + Vector3(0, 1.4, 0)
	var q := PhysicsRayQueryParameters3D.create(chest, tip, 1, [get_rid()])
	var wall := get_world_3d().direct_space_state.intersect_ray(q)
	if wall:
		return wall.position + (chest - tip).normalized() * 0.15
	return tip

func _combat(delta: float, firing: bool) -> void:
	if Input.is_action_just_pressed("melee") and Game.weapons.has("hammer"):
		_melee()
	if current_weapon == "phaser":
		_phaser(delta, firing)
		return
	_phaser_beam.visible = false
	if current_weapon == "prism":
		_prism(delta, firing)
		return
	if current_weapon == "grav":
		var core: Node3D = weapon_models["grav"].get_node("Core")
		core.scale = Vector3.ONE * ((1.0 + sin(Time.get_ticks_msec() * 0.008) * 0.2) if grav_ready() else 0.4)
		if firing and not grav_ready() and Input.is_action_just_pressed("fire"):
			Sfx.play("ui", -10.0, 0.5)
	if current_weapon == "disc":
		var blade: Node3D = weapon_models["disc"].get_node("Blade")
		blade.visible = disc_ready()
		blade.rotation.x += delta * 4.0
	if not firing or _fire_cd > 0.0 or _melee_cd > 0.1:
		return
	_face_aim_t = 0.6
	var target := aim_point()
	var from := muzzle_position()
	match current_weapon:
		"blaster":
			if overheated:
				return
			var dir := (target - from).normalized()
			dir = (dir + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.008).normalized()
			var p := Projectile.spawn(get_parent(), from, dir * 95.0, Game.weapon_damage("blaster", 9.0), "blaster", "player", Color(1.0, 0.6, 0.2))
			p.exclude = [get_rid()]
			if Mastery.evolved("blaster"):
				p.explode_radius = 1.5
			_fire_cd = 0.13 / (1.0 + 0.06 * Mastery.rank("hands"))
			heat += 4.7 if Mastery.trick("blaster") else 7.0
			if heat >= 100.0:
				overheated = true
				Sfx.play("wpn_overheat", -4.0)
				FX.dust(from, 6, 0.35, Color(0.9, 0.9, 0.95, 0.6), 1.2)
			Sfx.play("blaster", -7.0, 1.0 + heat * 0.0016)
			_recoil("blaster")
		"crossbow":
			if Game.thorns <= 0:
				if Input.is_action_just_pressed("fire"):
					Game.notify.emit("Out of thorns - pick up a bundle, or buy some from Dez.", Color(1, 0.6, 0.4))
					Sfx.play("wpn_dry", -4.0)
				return
			Game.thorns -= 1
			Game.stats_changed.emit()
			var dir2 := (target - from).normalized()
			for k in ([0, -1, 1] if Mastery.evolved("crossbow") else [0]):
				var p2 := Projectile.spawn(get_parent(), from, dir2.rotated(Vector3.UP, k * 0.07) * 80.0,
					Game.weapon_damage("crossbow", 48.0), "bolt", "player", Color(0.5, 1.0, 0.4))
				p2.gravity = 3.0
				p2.exclude = [get_rid()]
				if Game.upgrades.get("crossbow", 0) >= 2:
					p2.explode_radius = 2.5
			_fire_cd = (0.5 if Mastery.trick("crossbow") else 0.75) / (1.0 + 0.06 * Mastery.rank("hands"))
			Sfx.play("crossbow", -3.0)
			get_tree().create_timer(0.3, false).timeout.connect(func(): Sfx.play("wpn_crossbow_recock", -10.0))
			_recoil("crossbow")
		"scattergun":
			var base := (target - from).normalized()
			var right := base.cross(Vector3.UP).normalized()
			var up := right.cross(base).normalized()
			for i in (14 if Mastery.evolved("scattergun") else 9):
				var spread := right * randf_range(-1, 1) * 0.085 + up * randf_range(-1, 1) * 0.06
				var p3 := Projectile.spawn(get_parent(), from, (base + spread).normalized() * 85.0, Game.weapon_damage("scattergun", 7.5),
					"pellet", "player", Color(1.0, 0.4, 0.6))
				p3.life = 0.48 if Mastery.trick("scattergun") else 0.32
				p3.exclude = [get_rid()]
			_fire_cd = 0.8 / (1.0 + 0.06 * Mastery.rank("hands"))
			Sfx.play("wpn_scatter", -2.0)
			get_tree().create_timer(0.34, false).timeout.connect(func(): Sfx.play("wpn_scatter_pump", -8.0))
			shove(Vector3(-base.x, 0, -base.z) * 5.0)
			_recoil("scattergun")
		"arc":
			_arc_fire(from, target)
		"seeker":
			_seeker_fire(from, target)
		"frost":
			_frost_fire(from, target)
		"grav":
			if grav_ready():
				_grav_fire(from, target)
		"disc":
			if disc_ready():
				_disc_fire(from, target)

func _prism(delta: float, firing: bool) -> void:
	## Hold fire to charge the crystal, release to fire a piercing beam.
	## Only a full charge can crack starglass.
	var core: Node3D = weapon_models["prism"].get_node("Core")
	if _melee_cd > 0.1:
		prism_charge = 0.0
	elif firing and _fire_cd <= 0.0:
		_face_aim_t = 0.6
		var charge_time: float = maxf(0.6, 1.2 - Game.upgrades.get("prism", 0) * 0.15) * (0.67 if Mastery.trick("prism") else 1.0)
		var before := prism_charge
		prism_charge = minf(1.0, prism_charge + delta / charge_time)
		if before < 1.0 and prism_charge >= 1.0:
			Sfx.play("ui", -2.0, 1.9)
			FX.flash(muzzle_position(), Color(1, 1, 1), 0.3, 0.1)
		Sfx.loop("prism", "electric_loop", true, -14.0 + prism_charge * 8.0, 0.6 + prism_charge * 0.9)
	else:
		Sfx.loop("prism", "electric_loop", false)
	if not firing and prism_charge > 0.0 and _melee_cd <= 0.1:
		if prism_charge >= 0.12:
			_prism_fire(prism_charge)
		prism_charge = 0.0
	var pulse := 1.0 + prism_charge * 2.2 + (sin(Time.get_ticks_msec() * 0.03) * 0.3 * prism_charge)
	core.scale = Vector3.ONE * pulse

func _prism_fire(charge: float) -> void:
	var full := charge >= 0.98
	_fire_cd = 0.35
	_face_aim_t = 0.6
	var from := muzzle_position()
	var target := aim_point()
	var dir := (target - from).normalized()
	var reach := 95.0
	var space := get_world_3d().direct_space_state
	var end := from + dir * reach
	var hits: Array = []
	var q := PhysicsRayQueryParameters3D.create(from, end)
	q.exclude = [get_rid()]
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	if hit:
		end = hit.position
		var wt := FX.damage_target(hit.collider)
		if wt != null:
			hits.append(wt)
	# The beam pierces every body between the muzzle and the wall it stops at
	var ex: Array = [get_rid()]
	for i in 10:
		var q2 := PhysicsRayQueryParameters3D.create(from, end)
		q2.exclude = ex
		q2.collision_mask = 4 | 8
		var h2 := space.intersect_ray(q2)
		if not h2:
			break
		ex.append(h2.rid)
		var t := FX.damage_target(h2.collider)
		if t != null and not t in hits:
			hits.append(t)
	var seg := end - from
	var seg_len := seg.length()
	var width := 0.7 + charge * 0.7
	for e in get_tree().get_nodes_in_group("damageable"):
		var n3 := e as Node3D
		if n3 == null or n3 == self or n3 in hits or not n3.is_visible_in_tree():
			continue
		if n3.get("forwarder") and n3.get("boss") in hits:
			continue
		var hr: float = n3.get("hit_radius") if n3.get("hit_radius") != null else 0.6
		var best := 1e9
		for off in [0.2, 0.9, 1.6]:
			var c: Vector3 = n3.global_position + Vector3.UP * off
			var tt: float = clampf((c - from).dot(seg) / maxf(0.001, seg_len * seg_len), 0.0, 1.0)
			best = minf(best, c.distance_to(from + seg * tt))
		if best < width + hr:
			hits.append(n3)
	var dmg := Game.weapon_damage("prism", 14.0 + 76.0 * charge) * (1.5 if full and Mastery.evolved("prism") else 1.0)
	var kind := "prism_full" if full else "prism"
	for t2 in hits:
		if is_instance_valid(t2) and t2.has_method("take_damage"):
			t2.take_damage(dmg, from, kind)
	_prism_beam_fx(from, end, charge, full)
	shove(Vector3(-dir.x, 0, -dir.z) * (2.0 + charge * 6.0))
	_recoil("prism", 0.35 + charge * 0.65)
	Sfx.play("wpn_prism_fire", -6.0 + charge * 5.0, 1.25 - charge * 0.25)
	if full:
		Sfx.play("exp_sub_layer", -6.0)
		if not hits.is_empty():
			Feel.hitstop(0.05)

func _prism_beam_fx(from: Vector3, end: Vector3, charge: float, full: bool) -> void:
	var col := Color(1.0, 0.95, 0.8) if full else Color(1.0, 0.72, 0.95)
	var root := Node3D.new()
	get_parent().add_child(root)
	root.top_level = true
	var dir := (end - from).normalized()
	root.global_position = (from + end) * 0.5
	root.look_at(root.global_position + dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	root.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	var seg_len := from.distance_to(end)
	var r := 0.05 + charge * 0.14
	var outer := Build.cyl(root, r * 1.8, seg_len, Build.glow(col, 3.0), Vector3.ZERO, Vector3.ZERO, -1.0, 8)
	var inner := Build.cyl(root, r * 0.7, seg_len, Build.glow(Color(1, 1, 1), 6.0), Vector3.ZERO, Vector3.ZERO, -1.0, 8)
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if full:
		for k in 3:
			var band := Build.cyl(root, r * 2.6, seg_len, Build.glow([Color(1, 0.4, 0.5), Color(0.4, 1, 0.6), Color(0.45, 0.6, 1)][k], 1.5),
				Vector3(cos(k * 2.1) * r, 0, sin(k * 2.1) * r), Vector3.ZERO, -1.0, 6)
			band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			band.transparency = 0.5
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3(0.05, 1.0, 0.05), 0.3 if full else 0.2).set_ease(Tween.EASE_IN)
	tw.tween_callback(root.queue_free)
	FX.flash(from, col, 0.4 + charge * 0.4, 0.1)
	FX.flash(end, col, 0.6 + charge * 1.2, 0.15)
	FX.sparks(end, col, int(6 + charge * 14), 6.0)

## The Grav Sling: one gravity well at a time. The orb flies slow and drops a little.
func _grav_fire(from: Vector3, target: Vector3) -> void:
	_fire_cd = 0.4
	var flight_time := minf(from.distance_to(target), 45.0) / 30.0
	var aim_point := target + Vector3.UP * (0.5 * 4.0 * flight_time * flight_time)
	var dir := (aim_point - from).normalized()
	var orb := GravWell.throw(get_parent(), from, dir, [get_rid()], Game.upgrades.get("grav", 0))
	orb.on_well = func(w: GravWell): _grav_well = w
	_grav_orb = orb
	Sfx.play("wpn_grav_open", -3.0)
	shove(Vector3(-dir.x, 0, -dir.z) * 3.0)
	_recoil("grav")

## The Ricochet Disc: one blade, thrown and caught. It chains between targets on its own.
func _disc_fire(from: Vector3, target: Vector3) -> void:
	_fire_cd = 0.3
	var dir := (target - from).normalized()
	var excl: Array[RID] = [get_rid()]
	_disc = RicochetDisc.throw(get_parent(), from, dir, self, excl, Game.upgrades.get("disc", 0))
	(_disc as RicochetDisc).returned.connect(func():
		_fire_cd = minf(_fire_cd, 0.1)
		Sfx.play("pickup", -12.0, 1.6))
	Sfx.play("wpn_disc_throw", -3.0)
	_recoil("disc")

func disc_ready() -> bool:
	return _fire_cd <= 0.0 and not is_instance_valid(_disc)

func grav_ready() -> bool:
	return _fire_cd <= 0.0 and not is_instance_valid(_grav_orb) and not is_instance_valid(_grav_well)

func grav_ready_fraction() -> float:
	if is_instance_valid(_grav_orb):
		return 0.0
	if is_instance_valid(_grav_well):
		return _grav_well.progress()
	return 1.0 - clampf(_fire_cd / 0.4, 0.0, 1.0)

func _frost_fire(from: Vector3, target: Vector3) -> void:
	## A stream of ice shards: each one chills what it hits, enough of them freeze it solid.
	_fire_cd = (0.1 if Mastery.trick("frost") else 0.15) / (1.0 + 0.06 * Mastery.rank("hands"))
	var dir := (target - from).normalized()
	dir = (dir + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.015).normalized()
	var p := Projectile.spawn(get_parent(), from, dir * 70.0, Game.weapon_damage("frost", 6.0), "frost", "player", Color(0.55, 0.88, 1.0))
	p.exclude = [get_rid()]
	p.life = 0.55
	if Mastery.evolved("frost"):
		p.explode_radius = 1.8
	Sfx.play("wpn_frost", -9.0)
	_recoil("frost")

func _seeker_fire(from: Vector3, target: Vector3) -> void:
	## Four micro-rockets that each lock onto a different foe in front of Jax (or fly straight).
	_fire_cd = 1.1 / (1.0 + 0.06 * Mastery.rank("hands"))
	var volley := 6 if Mastery.trick("seeker") else 4
	var dir := (target - from).normalized()
	var picks: Array = []
	for e in get_tree().get_nodes_in_group("damageable"):
		var n3 := e as Node3D
		if n3 == null or n3 == self or not n3.is_visible_in_tree() or n3.get("_dead"):
			continue
		if not (n3.is_in_group("enemy") or n3.has_method("seeker_lockable")) or n3.get("burrowed"):
			continue
		var to := n3.global_position + Vector3.UP - from
		var d := to.length()
		if d > 48.0 or to.normalized().dot(dir) < 0.82:
			continue
		picks.append([to.normalized().dot(dir) * 2.0 - d / 48.0, n3])
	picks.sort_custom(func(a, b): return a[0] > b[0])
	var right := dir.cross(Vector3.UP).normalized()
	if right.length() < 0.1:
		right = Vector3.RIGHT
	# The rockets leave in a quick ripple, the first on the trigger pull itself
	for i in volley:
		if i > 0:
			await get_tree().create_timer(0.05, false).timeout
			if dead or not is_inside_tree():
				return
		from = muzzle_position()
		Sfx.play("wpn_seeker", -5.0, 0.95 + i * 0.06)
		_recoil("seeker", 0.6)
		var launch := (dir + right * (-0.45 + i * 0.9 / (volley - 1)) + Vector3.UP * 0.35).normalized()
		var p := Projectile.spawn(get_parent(), from + right * (-0.1 + i * 0.07), launch * 34.0, Game.weapon_damage("seeker", 16.0),
			"seeker", "player", Color(0.3, 1.0, 0.8))
		p.exclude = [get_rid()]
		p.explode_radius = 3.2 if Mastery.evolved("seeker") else 2.0
		p.life = 2.6
		p.turn_rate = 5.5
		if not picks.is_empty():
			var tgt = picks[i % picks.size()][1]
			if not is_instance_valid(tgt):
				continue
			p.homing_target = tgt
			# Rockets locked onto a boss's drone fly past the boss's own hull
			var owner_boss = tgt.get("boss")
			if owner_boss != null and is_instance_valid(owner_boss) and owner_boss.get("_body") != null:
				p.exclude.append(owner_boss._body.get_rid())
		else:
			p.velocity = (dir + right * (-0.06 + i * 0.04)).normalized() * 40.0

func _arc_fire(from: Vector3, target: Vector3) -> void:
	## Chain lightning: strikes whatever is under the crosshair (or the nearest foe in front),
	## then leaps to up to three more enemies close by.
	_fire_cd = (0.4 if Mastery.evolved("arc") else 0.6) / (1.0 + 0.06 * Mastery.rank("hands"))
	var most := 6 if Mastery.trick("arc") else 4
	var dir := (target - from).normalized()
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 32.0)
	q.exclude = [get_rid()]
	q.collision_mask = 1 | 4 | 8
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var first: Node = null
	var end: Vector3 = from + dir * 32.0
	if hit:
		end = hit.position
		first = FX.damage_target(hit.collider)
	if first == null:
		var best := 1e9
		for e in get_tree().get_nodes_in_group("damageable"):
			var n3 := e as Node3D
			if n3 == null or n3 == self or not n3.is_visible_in_tree():
				continue
			var c := n3.global_position + Vector3.UP
			var to := c - from
			var d := to.length()
			if d > 26.0 or to.normalized().dot(dir) < 0.94:
				continue
			if d < best:
				best = d
				first = n3
	var hits: Array = []
	var dmg := Game.weapon_damage("arc", 26.0)
	var at := from
	var next := first
	while next != null and hits.size() < most:
		var n4 := next as Node3D
		var c2 := n4.global_position + Vector3.UP * 0.9
		_arc_bolt(at, c2)
		next.take_damage(dmg, at, "arc")
		hits.append(next)
		FX.sparks(c2, Color(0.75, 0.6, 1.0), 8, 5.0)
		at = c2
		dmg *= 0.8
		next = null
		var bd := 9.5
		for e in get_tree().get_nodes_in_group("enemy"):
			if e in hits or not is_instance_valid(e) or e.burrowed:
				continue
			var d2: float = e.global_position.distance_to(n4.global_position)
			if d2 < bd:
				bd = d2
				next = e
	if hits.is_empty():
		_arc_bolt(from, end)
		FX.sparks(end, Color(0.75, 0.6, 1.0), 6, 4.0)
	Sfx.play("wpn_arc", -3.0)
	for k in range(1, hits.size()):
		get_tree().create_timer(0.05 * k, false).timeout.connect(func(): Sfx.play("wpn_arc_hop", -8.0, 1.0 + k * 0.18))
	_recoil("arc")

func _arc_bolt(a: Vector3, b: Vector3) -> void:
	var segs := 6
	var prev := a
	var side := (b - a).cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var up := side.cross(b - a).normalized()
	for i in range(1, segs + 1):
		var t := float(i) / segs
		var p := a.lerp(b, t)
		if i < segs:
			p += side * randf_range(-0.45, 0.45) + up * randf_range(-0.35, 0.35)
		FX.beam(prev, p, Color(0.78, 0.62, 1.0), 0.045, 0.12)
		prev = p

func _phaser(delta: float, firing: bool) -> void:
	var on := firing and phaser_energy > 0.0 and _melee_cd <= 0.1
	Sfx.loop("phaser", "wpn_phaser_loop", on, -9.0, 0.95 + _phaser_ramp * 0.3)
	if on and not _phaser_beam.visible:
		Sfx.play("wpn_phaser_start", -8.0)
	if not on:
		if _phaser_beam.visible:
			Sfx.play("wpn_phaser_end", -10.0)
		_phaser_beam.visible = false
		_phaser_ramp = 0.0
		return
	_phaser_ramp = minf(1.0, _phaser_ramp + delta / 1.2)
	_gun_kick = lerpf(_gun_kick, 0.02 + randf() * 0.005, 0.3)
	bloom = 0.3 + _phaser_ramp * 0.3
	_face_aim_t = 0.6
	phaser_energy = max(0.0, phaser_energy - delta * (18.0 if Mastery.trick("phaser") else 24.0))
	var from := muzzle_position()
	var target := aim_point()
	var q := PhysicsRayQueryParameters3D.create(from, from + (target - from).normalized() * 45.0)
	q.exclude = [get_rid()]
	q.collision_mask = 1 | 4 | 8
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var end: Vector3 = hit.position if hit else from + (target - from).normalized() * 45.0
	var len := from.distance_to(end)
	_phaser_beam.visible = true
	_phaser_beam.global_position = (from + end) * 0.5
	var dir := (end - from).normalized()
	_phaser_beam.look_at(_phaser_beam.global_position + dir, Vector3.UP if abs(dir.y) < 0.99 else Vector3.RIGHT)
	_phaser_beam.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	_phaser_beam.scale = Vector3(0.6 + _phaser_ramp + sin(Time.get_ticks_msec() * 0.05) * 0.2, len,
		0.6 + _phaser_ramp + sin(Time.get_ticks_msec() * 0.05) * 0.2)
	_phaser_tick -= delta
	if _phaser_tick <= 0.0:
		_phaser_tick = 0.1
		if hit and randf() < 0.4:
			FX.flash(end, Color(0.5, 0.85, 1.0), 0.18, 0.1)
		FX.sparks(end, Color(0.5, 0.85, 1.0), 4, 3.0)
		if hit:
			var t := FX.damage_target(hit.collider)
			if t != null:
				t.take_damage(Game.weapon_damage("phaser", 34.0) * 0.1, from, "phaser")
				if Mastery.evolved("phaser"):
					for e in get_tree().get_nodes_in_group("enemy"):
						if e != t and is_instance_valid(e) and not e.burrowed and e.global_position.distance_to(end) < 8.0:
							_arc_bolt(end, e.global_position + Vector3.UP * 0.9)
							e.take_damage(Game.weapon_damage("phaser", 34.0) * 0.07, end, "phaser")
							break

func _melee() -> void:
	if _melee_cd > 0.0:
		_melee_buffer = 0.2
		return
	if _slam_ready():
		slamming = true
		_slam_t = 0.14
		_slam_from = global_position.y
		_melee_cd = 0.5
		_draw_hammer()
		model.flip_t = 0.0
		Sfx.play("swing_heavy", -3.0, 0.8)
		_boots(1.6, 0.3)
		return
	_combo = (_combo + 1) % 3 if _combo_window > 0.0 else 0
	_combo_window = 0.7
	_melee_cd = 0.38 if _combo < 2 else 0.6
	_draw_hammer()
	model.attack(_combo)
	Sfx.play("swing_heavy" if _combo == 2 else "swing_light", -4.0)
	# Turn to face what the camera is looking at, with a short lunge
	_facing = yaw + PI
	var fwd := Basis(Vector3.UP, _facing) * Vector3(0, 0, 1)
	var nearest := _nearest_enemy(5.0)
	if nearest != null:
		var to: Vector3 = nearest.global_position - global_position
		to.y = 0
		if to.length() > 0.1:
			fwd = to.normalized()
			_facing = atan2(fwd.x, fwd.z)
	# The lunge covers just the gap to the target, quickly
	var gap := 0.6
	if nearest != null:
		var nr: float = nearest.get("hit_radius") if nearest.get("hit_radius") != null else 0.6
		gap = clampf(nearest.global_position.distance_to(global_position) - nr - 1.3, 0.2, 2.6 if _combo < 2 else 3.6)
	_lunge_v = fwd * gap / 0.1
	_lunge_t = 0.1
	var step := _combo
	get_tree().create_timer(0.13 if step < 2 else 0.17, false).timeout.connect(func(): _melee_hit(step))
	get_tree().create_timer(0.7, false).timeout.connect(_maybe_stow_hammer)

## A slam needs height, solid ground below, and nobody up here to hit instead.
func _slam_ready() -> bool:
	if is_on_floor() or slamming or gliding or swimming or _launch_t > 0.0 or _dash_t > 0.0 or velocity.y > 9.0:
		return false
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 40.0, 1, [get_rid()])
	var under := get_world_3d().direct_space_state.intersect_ray(q)
	if under.is_empty() or global_position.y - under["position"].y < 1.7 or under["position"].y < Terrain.water_level:
		return false
	var near := _nearest_enemy(4.0)
	return near == null or near.global_position.y < global_position.y - 1.4

func _slam_step(delta: float) -> void:
	if dead or swimming or gliding or _dash_t > 0.0 or _launch_t > 0.0 or not controls_enabled:
		slamming = false
		return
	_slam_t -= delta
	_melee_cd = maxf(_melee_cd, 0.2)
	velocity.y = 1.2 if _slam_t > 0.0 else -34.0
	if _slam_t <= 0.0:
		_boots(2.4, 0.1)
	# Something is holding him up that is not a floor, a robot's head for one: that will do
	if _slam_t < -0.12 and get_real_velocity().y > -2.0:
		_slam_land()

## The hammer meets the ground: harder and wider the further he fell.
func _slam_land() -> void:
	slamming = false
	var drop := clampf((_slam_from - global_position.y) / 9.0, 0.0, 1.0)
	var fwd := Basis(Vector3.UP, _facing) * Vector3(0, 0, 1)
	var spot := global_position + fwd * 0.9 + Vector3.UP * 0.1
	var reach := lerpf(3.4, 5.2, drop) + (0.8 if Mastery.trick("hammer") else 0.0)
	var dmg := Game.weapon_damage("hammer", lerpf(30.0, 48.0, drop))
	model.attack(2)
	model._attack_t = HeroRig.SWING_TIME * 0.5
	_melee_cd = 0.42
	_combo_window = 0.0
	_fall_v = 0.0
	velocity.x = 0.0
	velocity.z = 0.0
	for e in get_tree().get_nodes_in_group("damageable"):
		var er: float = e.get("hit_radius") if e.get("hit_radius") != null else 0.5
		var to: Vector3 = e.global_position - spot
		var tall: float = e.cfg["height"] if e is Enemy else 1.8
		if to.y < 2.6 and to.y > -tall - 0.9 and Vector2(to.x, to.z).length() < reach + er:
			# Square on its head: that hurts more, and he springs off it
			var on_top := to.y < -tall * 0.6 and Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length() < er + 0.7
			e.take_damage(dmg * (1.4 if on_top else 1.0), global_position, "hammer_slam")
			if on_top:
				velocity.y = 9.0
				_jump_cut_ok = false
				_air_jumps = maxi(_air_jumps, 1)
			FX.sparks(e.global_position + Vector3.UP * 0.6, Color(1.0, 0.8, 0.35), 10, 7.0)
	FX.ring(spot, Color(1.0, 0.8, 0.35), reach + 1.0, 0.35)
	FX.ring(spot, Color(0.35, 0.95, 1.0), reach * 0.6, 0.25)
	FX.dust(spot, 16, 0.9, Color(0.75, 0.7, 0.62, 0.6), 5.0)
	FX.debris(spot, Color(0.5, 0.46, 0.42), 8, 6.0, 0.14)
	FX.postmark(spot, get_floor_normal(), _facing + PI, 1.7)
	Sfx.play("slam_heavy", -2.0)
	Sfx.play("land_hard", -4.0)
	_dip_v -= 4.0
	_fov_punch = -5.0
	add_trauma(0.45 + 0.25 * drop)
	Feel.hitstop(0.08)
	Feel.rumble(0.5, 0.8, 0.2)
	get_tree().create_timer(0.7, false).timeout.connect(_maybe_stow_hammer)

func _maybe_stow_hammer() -> void:
	if _melee_cd <= 0.0 and hammer_model.get_parent() != model.torso:
		_stow_hammer()

func _nearest_enemy(max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_d := max_dist
	for e in get_tree().get_nodes_in_group("enemy"):
		var d: float = e.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = e
	return best

func _melee_hit(step: int) -> void:
	if dead:
		return
	var fwd := Basis(Vector3.UP, _facing) * Vector3(0, 0, 1)
	var dmg := Game.weapon_damage("hammer", [20.0, 20.0, 38.0][step])
	var hit_any := false
	for e in get_tree().get_nodes_in_group("damageable"):
		var to: Vector3 = (e.global_position + Vector3.UP * 0.5) - (global_position + Vector3.UP * 0.9)
		var reach: float = (3.7 if Mastery.trick("hammer") else 2.9) + (e.get("hit_radius") if e.get("hit_radius") != null else 0.0)
		if to.length() < reach and fwd.dot(Vector3(to.x, 0, to.z).normalized()) > 0.2:
			e.take_damage(dmg, global_position, "hammer" if step < 2 else "hammer_heavy")
			hit_any = true
			var er: float = e.get("hit_radius") if e.get("hit_radius") != null else 0.5
			var spot: Vector3 = e.global_position + Vector3.UP * 0.9 - to.normalized() * minf(er, 1.5)
			FX.flash(spot, Color(1.0, 0.85, 0.35), 0.4 if step < 2 else 0.65, 0.12)
			FX.sparks(spot, Color(1.0, 0.8, 0.35), 10 + step * 4, 7.0)
	_kick_v += [Vector2(0.6, -0.9), Vector2(0.4, 0.9), Vector2(-1.8, 0.0)][step] * 34.0
	if hit_any:
		Sfx.play("clang", -3.0, 1.0 - step * 0.12)
		if step == 2:
			Sfx.play("slam_heavy", -5.0)
			_fov_punch = -4.0
		Feel.hitstop(0.09 if step == 2 else 0.045)
		add_trauma(0.4 if step == 2 else 0.18)
	else:
		var wq := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.1, global_position + Vector3.UP * 1.1 + fwd * 2.0, 1, [get_rid()])
		var wall := get_world_3d().direct_space_state.intersect_ray(wq)
		if wall:
			Sfx.play("imp_world_metal", -6.0)
			FX.sparks(wall.position, Color(1.0, 0.85, 0.4), 8, 5.0)
			add_trauma(0.12)
	if step == 2 and Mastery.evolved("hammer"):
		FX.ring(global_position + Vector3.UP * 0.1, Color(1.0, 0.75, 0.3), 7.5, 0.4)
		FX.dust(global_position, 14, 0.8)
		for e in get_tree().get_nodes_in_group("enemy"):
			var d: float = e.global_position.distance_to(global_position)
			if d > 3.7 and d < 7.5 and not e.burrowed:
				e.take_damage(dmg * 0.7, global_position, "hammer_heavy")
	if step == 2:
		FX.ring(global_position + Vector3.UP * 0.1 + fwd * 1.0, Color(1.0, 0.8, 0.3), 2.5, 0.3)
		if is_on_floor():
			FX.postmark(global_position + fwd * 1.5 + Vector3.UP * 0.05, get_floor_normal(), _facing + PI, 1.0)

# ------------------------------------------------------------------ damage
func take_damage(amount: float, from: Vector3, kind := "") -> void:
	if dead or ((_invuln > 0.0 or DialogueUI.open) and kind != "fall"):
		return
	amount *= (1.0 - 0.05 * Mastery.rank("skin")) * Game.damage_taken_multiplier() * (Game.threat() if kind != "fall" else 1.0)
	Game.health -= amount
	_since_hurt = 0.0
	_invuln = 0.35
	model.hurt()
	add_trauma(clampf(0.3 + amount / 100.0, 0.3, 0.7))
	Feel.hitstop(0.05)
	_fov_punch = -3.0
	Sfx.play("hurt", -2.0)
	var push := global_position - from
	push.y = 0
	if push.length() > 0.1:
		shove(push.normalized() * 8.0)
		velocity.y += 2.5
		_jump_cut_ok = false
	Game.stats_changed.emit()
	get_tree().call_group("hud", "on_player_hurt", amount)
	get_tree().call_group("pip", "on_player_hurt", amount)
	if Game.health <= 0.0 and kind != "fall" and Mastery.rank("wind") > 0 and _wind_cd <= 0.0:
		_wind_cd = 60.0
		_invuln = 2.0
		Game.health = Game.max_health * 0.25
		Game.stats_changed.emit()
		FX.ring(global_position + Vector3.UP * 0.2, Color(0.5, 1.0, 0.7), 5.0, 0.5)
		Feel.slowmo(0.35, 0.4, 0.5)
		Game.notify.emit("SECOND WIND!", Color(0.5, 1.0, 0.7))
	if Game.health <= 0.0:
		Game.health = 0.0
		dead = true
		Sfx.sting("death")
		Feel.slowmo(0.35, 0.4, 0.5)
		died.emit()

## Fires Jax along a ballistic arc that lands on `to` after `time` seconds (jump pads).
## Thrown straight up by something springy. Coming down on it with a slam throws him higher.
func bounce(v: Vector3) -> void:
	leave_rail()
	velocity = Vector3(velocity.x + v.x, v.y * (1.22 if slamming else 1.0), velocity.z + v.z)
	slamming = false
	_coyote = 0.0
	_air_jumps = 1
	_air_dash = true
	_jump_cut_ok = false
	_fall_v = 0.0
	model.flip_t = 0.0

func launch_to(to: Vector3, time := 1.4) -> void:
	leave_rail()
	var from := global_position
	velocity = (to - from) / time
	velocity.y = (to.y - from.y + 0.5 * GRAVITY * time * time) / time
	_launch_t = time
	_coyote = 0.0
	_air_jumps = 1
	_air_dash = true
	_jump_cut_ok = false
	_impulse = Vector3.ZERO
	Sfx.play("mach_jumppad", -3.0)
	_boots(2.0, time)

## Puts Jax back on solid ground after a fall, without counting as a death.
func recover_from_fall(at: Vector3, facing: float) -> void:
	leave_rail()
	_tether_release(Vector3.ZERO)
	global_position = at
	velocity = Vector3.ZERO
	_launch_t = 0.0
	_clear_motion()
	_facing = facing
	model.rotation.y = facing
	snap_camera_behind()
	_cam_target = at + Vector3(0, 1.65, 0)

func _clear_motion() -> void:
	slamming = false
	_impulse = Vector3.ZERO
	_lunge_t = 0.0
	_look_ahead = Vector3.ZERO
	_pos_a = global_position
	_pos_b = global_position
	_was_floor = true

## Over he goes, on to his back.
func go_down() -> void:
	velocity = Vector3(0, minf(velocity.y, 0.0), 0)
	model.pose = "down"
	model.aiming = false
	var at := global_position - Basis(Vector3.UP, model.rotation.y) * Vector3(0, 0, 0.7)
	get_tree().create_timer(HeroRig.GO_OVER, false).timeout.connect(func():
		if model.pose == "down":
			FX.dust(at + Vector3.UP * 0.1, 10, 0.45)
			Sfx.play("land_hard", -4.0, 0.9)
			add_trauma(0.35))

## And up again, once it is light enough to see it.
func get_up(wait: float) -> void:
	if model.pose == "down":
		await get_tree().create_timer(wait, false).timeout
		if is_inside_tree() and not dead:
			model.pose = ""

func respawn(at: Vector3, facing: float) -> void:
	leave_rail()
	clear_postmark()
	postmark_locked = false
	_tether_release(Vector3.ZERO)
	at = Tidy.clear(self, at, 0.42)
	global_position = at
	velocity = Vector3.ZERO
	dead = false
	_clear_motion()
	Game.health = Game.max_health
	heat = 0.0
	overheated = false
	phaser_energy = 100.0
	_facing = facing
	model.rotation.y = facing
	snap_camera_behind()
	_cam_target = at + Vector3(0, 1.65, 0)
	get_up(0.75)
	Game.stats_changed.emit()

# ------------------------------------------------------------------ Spark Boots
## In the air and close above a rail: the boots grab it.
func _rail_catch() -> void:
	if velocity.y > 5.0:
		return
	for r in get_tree().get_nodes_in_group("grind_rail"):
		var g := r as GrindRail
		if not g.enabled or (g == _rail_off and _rail_cd > 0.0) or not (g.free or Game.flags.has("rail_boots")):
			continue
		var s := g.nearest(global_position)
		var p := g.at(s)
		if Vector2(p.x - global_position.x, p.z - global_position.z).length() < 1.15 and global_position.y > p.y - 0.7 and global_position.y < p.y + 0.9:
			var d := g.along(s)
			var flow := velocity.dot(d)
			if absf(flow) < 1.5:
				flow = (Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)).dot(d)
			if not g.loop and s < 2.0:
				flow = 1.0
			elif not g.loop and s > g.length - 2.0:
				flow = -1.0
			# A vine only goes one way: down
			if g.free and absf(g.at(0.0).y - g.at(g.length).y) > 3.0:
				flow = signf(g.at(0.0).y - g.at(g.length).y)
			_mount(g, s, signf(flow) if flow != 0.0 else 1.0)
			return

func _mount(g: GrindRail, s: float, dir: float) -> void:
	var carried := Vector2(velocity.x, velocity.z).length()
	rail = g
	rail_s = s
	rail_v = dir * clampf(maxf(absf(rail_v), carried), 12.0, 26.0)
	_rail_y = 0.0
	_rail_vy = 0.0
	_rail_hop = {}
	gliding = false
	_glider.visible = false
	_impulse = Vector3.ZERO
	_air_jumps = 1 + Mastery.rank("triple")
	_air_dash = true
	Sfx.play("imp_world_metal", -4.0, 1.4)
	FX.sparks(global_position, Color(1.0, 0.85, 0.5), 14, 6.0)
	add_trauma(0.12)
	Feel.rumble(0.3, 0.2, 0.12)

func leave_rail() -> void:
	if rail == null and _rail_hop.is_empty():
		return
	_rail_off = rail
	_rail_cd = 0.6
	rail = null
	_rail_hop = {}
	_rail_y = 0.0
	Sfx.loop("grind", "wpn_phaser_loop", false)

func is_grinding() -> bool:
	return rail != null or not _rail_hop.is_empty()

func _rail_move(delta: float, input: Vector2, sprinting: bool, aiming: bool, firing: bool) -> void:
	var before := global_position
	if dead:
		leave_rail()
		return
	if not _rail_hop.is_empty():
		# Between two rails: a quick arc to where the other one will be
		var h := _rail_hop
		h["t"] += delta / 0.4
		var k: float = minf(h["t"], 1.0)
		var to: GrindRail = h["to"]
		global_position = (h["from"] as Vector3).lerp(to.at(h["s"]) + Vector3.UP * 0.02, k) + Vector3.UP * sin(k * PI) * 1.7
		velocity = (global_position - before) / maxf(delta, 0.001)
		if k >= 1.0:
			_mount(to, h["s"], h["dir"])
	else:
		var d := rail.along(rail_s)
		var dir := signf(rail_v)
		var want := rail.speed * (1.3 if sprinting else 0.6 if input.y > 0.4 else 1.0) - d.y * dir * 15.0
		rail_v = dir * move_toward(absf(rail_v), clampf(want, 8.0, 30.0), (22.0 if want < absf(rail_v) else 15.0) * delta)
		rail_s += rail_v * delta
		if _rail_y > 0.0 or _rail_vy > 0.0:
			_rail_vy -= 25.0 * delta
			_rail_y = maxf(0.0, _rail_y + _rail_vy * delta)
			if _rail_y == 0.0:
				_rail_vy = 0.0
				Sfx.play("imp_world_metal", -10.0, 1.6)
				FX.sparks(global_position, Color(1.0, 0.85, 0.5), 8, 5.0)
		if rail.ends_at(rail_s):
			var out := d * absf(rail_v) * dir
			var pad := rail.landing
			var at_end := rail_s >= rail.length
			leave_rail()
			if pad != Vector3.INF and at_end:
				launch_to(pad, 1.1)
			else:
				velocity = out + Vector3.UP * 5.0
			return
		if rail.loop:
			rail_s = fposmod(rail_s, rail.length)
		global_position = rail.at(rail_s) + Vector3.UP * (0.02 + _rail_y)
		velocity = (global_position - before) / maxf(delta, 0.001)
		for b in rail.blocks:
			if b[2] and absf(b[0] - rail_s) < 0.9 and _rail_y < 0.75:
				rail.break_block(b)
				rail_v *= 0.55
				take_damage(10.0, global_position + d * dir * 2.0, "block")
				if rail == null:
					return
		if controls_enabled and Input.is_action_just_pressed("jump"):
			_rail_jump(input, d * dir)
		elif controls_enabled and Input.is_action_just_pressed("dodge"):
			# Step off, with a push to the side held
			var off := Basis(Vector3.UP, yaw) * Vector3(input.x, 0, input.y)
			var v := velocity * 0.6 + off * 7.0
			leave_rail()
			velocity = Vector3(v.x, 5.0, v.z)
			return
	# The camera drifts round to look along the rail unless it is being used
	var go := Vector3(velocity.x, 0, velocity.z)
	if go.length() > 2.0:
		if _look_t > 0.7 and not aiming and not firing:
			yaw = lerp_angle(yaw, atan2(-go.x, -go.z), clampf(delta * 2.6, 0.0, 1.0))
			pitch = lerpf(pitch, clampf(-0.16 + velocity.normalized().y * 0.5, -0.7, 0.4), clampf(delta * 2.0, 0.0, 1.0))
		_facing = lerp_angle(_facing, (yaw + PI) if (aiming or firing or _face_aim_t > 0.0) else atan2(go.x, go.z), clampf(delta * 14.0, 0.0, 1.0))
	model.rotation.y = _facing
	var turn := wrapf(_facing - _last_facing, -PI, PI) / maxf(delta, 0.001)
	_last_facing = _facing
	model.lean = lerpf(model.lean, clampf(-turn * 0.12, -0.5, 0.5), clampf(delta * 6.0, 0.0, 1.0))
	model.speed = 0.0
	model.grounded = _rail_y <= 0.0 and _rail_hop.is_empty()
	model.plants = false
	model.aiming = (aiming or firing or _face_aim_t > 0.0) and current_weapon != "" and _melee_cd <= 0.15
	model.aim_pitch = pitch + 0.15
	_fall_v = 0.0
	_rail_fx -= delta
	var touching := rail != null and _rail_y <= 0.0
	Sfx.loop("grind", "wpn_phaser_loop", touching, -17.0, 0.55 + absf(rail_v) * 0.02)
	if touching and _rail_fx <= 0.0:
		_rail_fx = 0.05
		FX.sparks(global_position, Color(1.0, 0.85, 0.5), 3, 4.0)
	_fov_add = maxf(_fov_add, absf(rail_v) * 0.2)
	if controls_enabled:
		_combat(delta, firing)

func _rail_jump(input: Vector2, go: Vector3) -> void:
	if _rail_y > 0.05:
		# A second jump in the air lets go of the rail
		var v := velocity
		leave_rail()
		velocity = Vector3(v.x, DOUBLE_JUMP_VELOCITY, v.z)
		_air_jumps = Mastery.rank("triple")
		_launch_t = 0.0
		model.flip_t = 0.0
		Sfx.play("boost", -2.0)
		return
	Sfx.play("jump", -3.0)
	if absf(input.x) > 0.4:
		var side := (Basis(Vector3.UP, yaw) * Vector3(signf(input.x), 0, 0)).normalized()
		var ahead := global_position + go * absf(rail_v) * 0.4
		var best := 9.0
		for r in get_tree().get_nodes_in_group("grind_rail"):
			var g := r as GrindRail
			if g == rail or not g.enabled:
				continue
			var s := g.nearest(ahead)
			var to := g.at(s) - ahead
			if to.length() < best and Vector3(to.x, 0, to.z).normalized().dot(side) > 0.3:
				best = to.length()
				_rail_hop = {"to": g, "s": s, "dir": 1.0 if g.along(s).dot(go) >= 0.0 else -1.0, "from": global_position, "t": 0.0}
		if not _rail_hop.is_empty():
			_rail_off = rail
			rail = null
			model.flip_t = 0.0
			return
	_rail_vy = 9.6
	_rail_y = 0.06

# ------------------------------------------------------------------ Postmark
func postmark_time() -> float:
	return 45.0 + 15.0 * Game.upgrades.get("postmark", 0)

func _postmark_step(delta: float) -> void:
	if postmark != null:
		if not is_instance_valid(postmark):
			postmark = null
			return
		postmark_t -= delta
		postmark.get_node("Ring").rotation.y += delta * 1.5
		postmark.get_node("Ring").scale = Vector3.ONE * (1.0 + sin(postmark_t * (4.0 if postmark_t > 8.0 else 14.0)) * 0.06)
		if postmark_t <= 0.0:
			clear_postmark()
			Sfx.play("ui", -4.0, 0.5)
			Game.notify.emit("Your postmark has faded.", Color(1.0, 0.6, 0.45))
	if not controls_enabled or dead or not Input.is_action_just_pressed("postmark"):
		return
	if postmark != null:
		recall()
	elif postmark_locked:
		Sfx.play("ui", -2.0, 0.5)
		Game.notify.emit("Nothing can be stamped in here.", Color(1.0, 0.6, 0.45))
	elif is_on_floor():
		_stamp()
	else:
		Sfx.play("ui", -6.0, 0.6)

func _stamp() -> void:
	var c := Color(1.0, 0.42, 0.28)
	postmark = Node3D.new()
	get_parent().add_child(postmark)
	postmark.global_position = global_position + Vector3.UP * 0.06
	postmark_t = postmark_time()
	var r := Build.pivot(postmark, Vector3.ZERO)
	r.name = "Ring"
	for k in [[0.85, 0.95], [0.6, 0.65]]:
		Build.torus(r, k[0], k[1], Build.glow(c, 3.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 12:
		var a := k * TAU / 12.0
		Build.box(r, Vector3(0.05, 0.03, 0.14), Build.glow(c, 3.0), Vector3(sin(a) * 1.06, 0, cos(a) * 1.06),
			Vector3(0, rad_to_deg(a), 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var beam := Build.cyl(postmark, 0.5, 5.0, Build.glow(Color(c, 0.1), 0.8), Vector3(0, 2.5, 0), Vector3.ZERO, 0.75, 20)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.light(postmark, Vector3(0, 0.6, 0), c, 1.2, 5.0)
	postmark.scale = Vector3.ONE * 2.2
	postmark.create_tween().tween_property(postmark, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	FX.ring(global_position + Vector3.UP * 0.1, c, 2.4, 0.3)
	FX.dust(global_position, 6, 0.4)
	Sfx.play("land_hard", -4.0, 1.5)
	Feel.rumble(0.3, 0.4, 0.1)
	_dip_v -= 1.6

## Snaps Jax back to his postmark, and knocks back anything standing on it.
func recall() -> void:
	leave_rail()
	if postmark == null or not is_instance_valid(postmark):
		return
	var from := global_position
	var to := postmark.global_position + Vector3.UP * 0.1
	var c := Color(1.0, 0.5, 0.35)
	_tether_release(Vector3.ZERO)
	FX.flash(from + Vector3.UP, c, 1.2, 0.25)
	FX.ring(from + Vector3.UP * 0.1, c, 2.0, 0.3)
	if from.distance_to(to) < 80.0:
		FX.beam(from + Vector3.UP, to + Vector3.UP, c, 0.16, 0.25)
	clear_postmark()
	_clear_motion()
	velocity = Vector3.ZERO
	global_position = to
	_pos_a = to
	_pos_b = to
	if from.distance_to(to) > 40.0:
		_cam_target = to + Vector3(0, 1.65, 0)
	_invuln = maxf(_invuln, 0.5)
	_fov_punch = 9.0
	FX.flash(to + Vector3.UP, c, 1.6, 0.3)
	FX.ring(to + Vector3.UP * 0.1, c, 5.0, 0.4)
	Sfx.play("en_recall", 0.0, 1.3)
	Feel.rumble(0.5, 0.5, 0.18)
	var reach: float = 4.5 + 0.5 * Game.upgrades.get("postmark", 0)
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(to) < reach:
			e.take_damage(Game.weapon_damage("postmark", 45.0), to, "hammer_heavy")
	postmark_used.emit(from, to)

func clear_postmark() -> void:
	if postmark != null and is_instance_valid(postmark):
		postmark.queue_free()
	postmark = null

# ------------------------------------------------------------------ Lumen Tether
func tether_range() -> float:
	return 34.0 + Game.upgrades.get("tether", 0) * 6.0

func tether_hang_time() -> float:
	return 3.5 + Game.upgrades.get("tether", 0) * 1.0

func is_tethered() -> bool:
	return _tether_mode != ""

func _tether_point(n: Node3D) -> Vector3:
	if n.has_method("tether_point"):
		return n.tether_point()
	if n is Enemy:
		var e := n as Enemy
		return e.global_position + Vector3.UP * float(e.cfg.get("height", 1.4)) * 0.6
	return n.global_position

func _hand_position() -> Vector3:
	if model and model.hand_l:
		return model.hand_l.global_position
	return global_position + Vector3(0, 1.3, 0)

func _scan_tether() -> void:
	## Picks the anchor, pull-point or enemy nearest the crosshair that the tether can reach.
	var origin := camera.global_position
	var fwd := -camera.global_basis.z
	var chest := global_position + Vector3.UP * 1.3
	var best: Node3D = null
	var best_score := INF
	for group in ["tether_anchor", "tether_pull", "enemy"]:
		var is_enemy: bool = group == "enemy"
		for n in get_tree().get_nodes_in_group(group):
			var n3 := n as Node3D
			if n3 == null or n3 == _tether_anchor or not n3.is_visible_in_tree():
				continue
			if n3.has_method("tether_enabled") and not n3.tether_enabled():
				continue
			var tp := _tether_point(n3)
			var dist := chest.distance_to(tp)
			if dist < 2.0 or dist > (22.0 if is_enemy else tether_range()):
				continue
			var ang := rad_to_deg(fwd.angle_to((tp - origin).normalized()))
			if ang > (5.0 if is_enemy else 9.0):
				continue
			var score := ang - (2.5 if group == "tether_anchor" else 0.0)
			if score >= best_score:
				continue
			if not _tether_clear(chest, tp):
				continue
			best = n3
			best_score = score
	tether_target = best

func _tether_clear(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	q.exclude = [get_rid()]
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit.position as Vector3).distance_to(b) < 1.5

func _tether_fire() -> void:
	if _tether_cd > 0.0:
		return
	if tether_target == null or not is_instance_valid(tether_target):
		_tether_cd = 0.25
		Sfx.play("ui", -10.0, 0.6)
		return
	_tether_cd = 0.35
	var t := tether_target
	Sfx.play("boost", -5.0, 1.8)
	Sfx.play("crystal", -9.0, 1.7)
	FX.flash(_hand_position(), Color(0.5, 1.0, 0.85), 0.3, 0.08)
	if t.is_in_group("tether_anchor"):
		_tether_anchor = t
		_tether_mode = "zip"
		_tether_t = 0.0
		_launch_t = 0.0
		_dash_t = 0.0
		var to := _tether_point(t) - global_position
		_zip_dir = Vector3(to.x, 0, to.z).normalized() if Vector2(to.x, to.z).length() > 0.1 else Basis(Vector3.UP, _facing) * Vector3(0, 0, 1)
		model.set_boot_glow(true, 1.5)
	elif t.has_method("tether_pull"):
		_tether_flash_t = 0.3
		_tether_flash_to = _tether_point(t)
		t.tether_pull(self)
		shake(0.25)
	elif t is Enemy:
		_tether_flash_t = 0.3
		_tether_flash_to = _tether_point(t)
		(t as Enemy).tether_yank(global_position)
		shake(0.2)

func _tether_move(delta: float) -> void:
	if not is_instance_valid(_tether_anchor) or dead:
		_tether_release(Vector3.ZERO)
		return
	_tether_t += delta
	_air_jumps = 1
	_air_dash = true
	var hold := _tether_point(_tether_anchor) + Vector3(0, -1.75, 0)
	if _tether_mode == "zip":
		var to := hold - global_position
		var d := to.length()
		if d < 0.9 or _tether_t > 2.6:
			if _tether_anchor.get("hang"):
				_tether_mode = "hang"
				_tether_t = 0.0
				velocity = Vector3.ZERO
				Sfx.play("pickup", -10.0, 1.5)
			else:
				_tether_release(_zip_dir * 4.0 + Vector3.UP * 5.0)
				return
		else:
			velocity = to / d * minf(TETHER_SPEED, d / maxf(delta, 0.001))
			if Vector2(to.x, to.z).length() > 0.3:
				_zip_dir = Vector3(to.x, 0, to.z).normalized()
			move_and_slide()
			_facing = lerp_angle(_facing, atan2(_zip_dir.x, _zip_dir.z), clamp(14.0 * delta, 0.0, 1.0))
	if _tether_mode == "hang":
		velocity = Vector3.ZERO
		global_position = global_position.lerp(hold, clamp(delta * 12.0, 0.0, 1.0))
		_facing = lerp_angle(_facing, yaw + PI, clamp(10.0 * delta, 0.0, 1.0))
		if controls_enabled and Input.is_action_just_pressed("jump"):
			_tether_release(Basis(Vector3.UP, yaw) * Vector3(0, 0, -1) * 5.0 + Vector3.UP * JUMP_VELOCITY)
			Sfx.play("jump", -4.0)
			return
		if controls_enabled and Input.is_action_just_pressed("tether") and tether_target != null:
			_tether_cd = 0.0
			_tether_fire()
			return
		if _tether_t > tether_hang_time():
			_tether_release(Vector3.ZERO)
			return
	model.rotation.y = _facing
	model.speed = 0.0
	model.grounded = false
	model.aiming = false

func _tether_release(v: Vector3) -> void:
	if _tether_mode == "":
		return
	_tether_mode = ""
	_tether_anchor = null
	velocity = v
	_coyote = 0.0
	_air_jumps = 1
	_air_dash = true
	model.set_boot_glow(false)

func _update_tether_beam(delta: float) -> void:
	var to := Vector3.ZERO
	if _tether_mode != "" and is_instance_valid(_tether_anchor):
		to = _tether_point(_tether_anchor)
	elif _tether_flash_t > 0.0:
		_tether_flash_t -= delta
		to = _tether_flash_to
	else:
		_tether_beam.visible = false
		return
	var from := _hand_position()
	var length := from.distance_to(to)
	if length < 0.2:
		_tether_beam.visible = false
		return
	var dir := (to - from) / length
	_tether_beam.visible = true
	_tether_beam.global_position = (from + to) * 0.5
	_tether_beam.look_at(_tether_beam.global_position + dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	_tether_beam.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	_tether_beam.scale = Vector3(1.0, length, 1.0)

# ------------------------------------------------------------------ interaction
# ------------------------------------------------------------------ Pip Uplink
func uplink_range() -> float:
	return 30.0 + Game.upgrades.get("uplink", 0) * 5.0

func uplink_point(n: Node3D) -> Vector3:
	if n.has_method("hack_point"):
		return n.hack_point()
	if n is Enemy:
		var e := n as Enemy
		return e.global_position + Vector3.UP * float(e.cfg.get("height", 1.4)) * 0.6
	return n.global_position

func _scan_uplink() -> void:
	## Picks the hackable machine or enemy nearest the crosshair that Pip can reach.
	var origin := camera.global_position
	var fwd := -camera.global_basis.z
	var chest := global_position + Vector3.UP * 1.3
	var best: Node3D = null
	var best_score := INF
	for group in ["hackable", "enemy"]:
		var is_enemy: bool = group == "enemy"
		for n in get_tree().get_nodes_in_group(group):
			var n3 := n as Node3D
			if n3 == null or not n3.is_visible_in_tree():
				continue
			if n3.has_method("hack_enabled") and not n3.hack_enabled():
				continue
			if is_enemy and ((n3 as Enemy).frozen_t > 0.0 or (n3 as Enemy).get("burrowed")):
				continue
			var tp := uplink_point(n3)
			var dist := chest.distance_to(tp)
			if dist < 1.5 or dist > (24.0 if is_enemy else uplink_range()):
				continue
			var ang := rad_to_deg(fwd.angle_to((tp - origin).normalized()))
			if ang > (6.0 if is_enemy else 10.0):
				continue
			var score := ang - (3.0 if not is_enemy else 0.0)
			if score >= best_score:
				continue
			if not _tether_clear(chest, tp):
				continue
			best = n3
			best_score = score
	uplink_target = best

func _uplink_fire() -> void:
	if _uplink_cd > 0.0:
		return
	_uplink_cd = 0.3
	var pip := get_tree().get_first_node_in_group("pip")
	if pip == null:
		return
	if pip.call("is_hacking"):
		Sfx.play("ui", -10.0, 0.7)
		return
	if uplink_target == null or not is_instance_valid(uplink_target):
		Sfx.play("ui", -10.0, 0.6)
		return
	pip.call("start_hack", uplink_target)

func _find_focus() -> void:
	var best: Node = null
	var best_score := 1e9
	var fwd := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
	for n in get_tree().get_nodes_in_group("interactable"):
		if not n.is_visible_in_tree() or not n.can_interact():
			continue
		var to: Vector3 = n.global_position - global_position
		var d := to.length()
		if d > n.radius:
			continue
		var score := d - fwd.dot(to.normalized()) * 1.5
		if score < best_score:
			best_score = score
			best = n
	focus = best
