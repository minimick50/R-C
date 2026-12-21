extends Node3D
## Builds the world (sea, islands, sky), spawns everything and runs the game rules.

const Toon = preload("res://scripts/toon.gd")
const PlayerScript = preload("res://scripts/player.gd")
const BoatScript = preload("res://scripts/boat.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const PickupScript = preload("res://scripts/pickup.gd")
const CameraRigScript = preload("res://scripts/camera_rig.gd")
const HudScript = preload("res://scripts/hud.gd")
const OCEAN_SHADER = preload("res://shaders/ocean.gdshader")
const RING_SHADER = preload("res://shaders/foam_ring.gdshader")

const PEARLS_TOTAL := 3
const HOME_SPAWN := Vector3(0, 2.5, 6)
const BOAT_DOCK := Vector3(28, 0, 2.6)

const SAND := Color(0.97, 0.87, 0.6)
const GRASS := Color(0.45, 0.78, 0.3)
const GRASS_DARK := Color(0.36, 0.68, 0.26)
const ROCK := Color(0.62, 0.6, 0.62)
const TRUNK := Color(0.62, 0.45, 0.28)
const LEAF := Color(0.3, 0.68, 0.25)
const WOOD := Color(0.6, 0.4, 0.22)

var state := "title"
var time := 0.0
var wind_dir := Vector3(1, 0, -0.4).normalized()
var glass := 0
var pearls := 0
var won := false

var player: CharacterBody3D
var boat: CharacterBody3D
var cam_rig: Node3D
var hud: CanvasLayer
var title_target: Node3D

var ocean: MeshInstance3D
var ocean_mat: ShaderMaterial
var ring_mat: ShaderMaterial
var wind_fx: CPUParticles3D
var clouds: Array[Node3D] = []
var birds: Array = []
var signs: Array = []
var sfx := {}
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_index := 0
var wind_cooldown := 0.0
var died_timer := -1.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 20261221
	_setup_input()
	_build_environment()
	_build_ocean()
	_build_islands()
	_build_sky_props()
	_spawn_actors()
	_build_wind_fx()
	_build_audio()
	hud = HudScript.new()
	hud.main = self
	add_child(hud)


# ---------------------------------------------------------------- input

func _setup_input() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE], "attack": [KEY_J], "roll": [KEY_SHIFT],
		"interact": [KEY_E], "wind_call": [KEY_R],
		"look_left": [], "look_right": [], "look_up": [], "look_down": [],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", mb)
	var buttons := {"jump": JOY_BUTTON_A, "attack": JOY_BUTTON_X, "roll": JOY_BUTTON_B,
		"interact": JOY_BUTTON_Y, "wind_call": JOY_BUTTON_RIGHT_SHOULDER}
	for action in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = buttons[action]
		InputMap.action_add_event(action, jb)
	var axes := {
		"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
		"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0],
		"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
		"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
	}
	for action in axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = axes[action][0]
		jm.axis_value = axes[action][1]
		InputMap.action_add_event(action, jm)


func _unhandled_input(event: InputEvent) -> void:
	if state != "title":
		return
	var start := false
	if event is InputEventMouseButton and event.pressed:
		start = true
	elif event is InputEventJoypadButton and event.pressed:
		start = true
	elif event.is_action_pressed("ui_accept"):
		start = true
	if start:
		get_viewport().set_input_as_handled()
		start_game()


func start_game() -> void:
	state = "play"
	hud.hide_title()
	cam_rig.orbit_mode = false
	cam_rig.target = player
	cam_rig.distance = 9.0
	cam_rig.height = 1.6
	cam_rig.yaw = 0.0
	cam_rig.pitch = -0.35
	player.controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.show_message("Welcome to the Gale Isles!\nThree Wind Pearls lie on the islands beyond. Take the boat at the dock and find them.", 7.0)


# ---------------------------------------------------------------- world

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.16, 0.45, 0.92)
	sm.sky_horizon_color = Color(0.7, 0.87, 1.0)
	sm.ground_bottom_color = Color(0.1, 0.35, 0.7)
	sm.ground_horizon_color = Color(0.7, 0.87, 1.0)
	sm.sun_angle_max = 12.0
	sm.sun_curve = 0.05
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.7, 0.88)
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.87, 1.0)
	env.fog_density = 0.0032
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.light_energy = 0.78
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)


func _build_ocean() -> void:
	ocean_mat = ShaderMaterial.new()
	ocean_mat.shader = OCEAN_SHADER
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	pm.subdivide_width = 160
	pm.subdivide_depth = 160
	ocean = MeshInstance3D.new()
	ocean.mesh = pm
	ocean.material_override = ocean_mat
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ocean)
	ring_mat = ShaderMaterial.new()
	ring_mat.shader = RING_SHADER
	ring_mat.set_shader_parameter("inner", 0.6)


func wave_height(x: float, z: float) -> float:
	# Must match shaders/wave.gdshaderinc.
	var t := time
	return sin(x * 0.18 + t * 1.1) * 0.22 + sin(z * 0.23 + t * 0.8) * 0.18 + sin((x + z) * 0.11 + t * 1.4) * 0.12


func _island(center: Vector3, r: float, hill := false) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_terrain(body, Toon.cyl(r, r * 1.45, 5.0, 28), SAND, Vector3(0, 0.7 - 2.5, 0))
	_terrain(body, Toon.cyl(r * 0.72, r * 0.86, 1.2, 28), GRASS, Vector3(0, 1.25, 0))
	if hill:
		_terrain(body, Toon.cyl(r * 0.33, r * 0.5, 2.0, 24), GRASS_DARK, Vector3(0, 2.8, 0))
	# Invisible wall that only the boat bumps into, so it can't beach itself.
	var barrier := StaticBody3D.new()
	barrier.collision_layer = 2
	barrier.collision_mask = 0
	body.add_child(barrier)
	var bcs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r * 1.16
	cyl.height = 6.0
	bcs.shape = cyl
	barrier.add_child(bcs)
	# Animated surf rings around the beach.
	var ring := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(r * 3.4, r * 3.4)
	pm.subdivide_width = 24
	pm.subdivide_depth = 24
	ring.mesh = pm
	ring.material_override = ring_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(ring)
	# Grass tufts and flowers.
	for i in int(r * 2.5):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * r * 0.68
		var p := Vector3(cos(a) * d, 1.85, sin(a) * d)
		if hill and d < r * 0.5:
			continue
		if rng.randf() < 0.25:
			var fc: Color = [Color(1, 0.95, 0.4), Color(1, 0.55, 0.7), Color(1, 1, 1)][rng.randi() % 3]
			Toon.add(body, Toon.cyl(0.02, 0.02, 0.3, 4), LEAF, p + Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE, false)
			Toon.add(body, Toon.sphere(0.1, 8, 4), fc, p + Vector3(0, 0.32, 0), Vector3.ZERO, Vector3.ONE, false)
		else:
			Toon.add(body, Toon.cyl(0.0, 0.18, 0.45, 5), GRASS_DARK, p + Vector3(0, 0.2, 0), Vector3(rng.randf_range(-15, 15), 0, rng.randf_range(-15, 15)), Vector3.ONE, false)
	return body


func _terrain(body: StaticBody3D, mesh: Mesh, color: Color, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Toon.mat(color, false)
	mi.position = pos
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_convex_shape()
	cs.position = pos
	body.add_child(cs)


func _collider(body: StaticBody3D, pos: Vector3, shape: Shape3D, rot := Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = pos
	cs.rotation_degrees = rot
	body.add_child(cs)


func _cyl_shape(r: float, h: float) -> CylinderShape3D:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	return c


func _box_shape(size: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = size
	return b


func _palm(body: StaticBody3D, pos: Vector3, h := 5.5) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rng.randf() * TAU
	body.add_child(root)
	var segs := 5
	var seg_len := h / segs
	var lean := rng.randf_range(0.05, 0.13)
	var node: Node3D = root
	for i in segs:
		var s := Node3D.new()
		s.position = Vector3(0, seg_len if i > 0 else 0.0, 0)
		s.rotation.x = lean
		node.add_child(s)
		Toon.add(s, Toon.cyl(0.2 - i * 0.02, 0.25 - i * 0.02, seg_len * 1.08, 10), TRUNK, Vector3(0, seg_len * 0.5, 0))
		node = s
	var top := Node3D.new()
	top.position.y = seg_len
	node.add_child(top)
	for i in 7:
		var leaf := Node3D.new()
		leaf.rotation = Vector3(-0.25, i * TAU / 7.0 + rng.randf_range(-0.2, 0.2), 0)
		top.add_child(leaf)
		Toon.add(leaf, Toon.box(Vector3(0.8, 0.06, 1.6)), LEAF, Vector3(0, 0, -0.8))
		var tip := Node3D.new()
		tip.position = Vector3(0, 0, -1.55)
		tip.rotation.x = -0.6
		leaf.add_child(tip)
		Toon.add(tip, Toon.box(Vector3(0.6, 0.06, 1.3)), LEAF, Vector3(0, 0, -0.6))
	for i in 3:
		var a := i * TAU / 3.0
		Toon.add(top, Toon.sphere(0.17, 10, 5), Color(0.45, 0.3, 0.15), Vector3(cos(a) * 0.22, -0.2, sin(a) * 0.22))
	_collider(body, pos + Vector3(0, h * 0.5, 0), _cyl_shape(0.3, h))


func _rock(body: StaticBody3D, pos: Vector3, s: float) -> void:
	Toon.add(body, Toon.sphere(1.0, 7, 4), ROCK, pos, Vector3(rng.randf_range(-20, 20), rng.randf() * 360, 0), Vector3(s, s * 0.75, s * rng.randf_range(0.8, 1.2)))
	var sh := SphereShape3D.new()
	sh.radius = s * 0.8
	_collider(body, pos, sh)


func _sign(body: StaticBody3D, pos: Vector3, text: String) -> void:
	Toon.add(body, Toon.box(Vector3(0.15, 1.4, 0.15)), WOOD, pos + Vector3(0, 0.7, 0))
	Toon.add(body, Toon.box(Vector3(1.4, 0.8, 0.12)), Color(0.78, 0.58, 0.35), pos + Vector3(0, 1.4, 0))
	for i in 3:
		Toon.add(body, Toon.box(Vector3(1.0 - i * 0.2, 0.06, 0.02)), Color(0.35, 0.22, 0.12), pos + Vector3(0, 1.6 - i * 0.18, -0.07), Vector3.ZERO, Vector3.ONE, false)
	_collider(body, pos + Vector3(0, 0.7, 0), _box_shape(Vector3(0.3, 1.4, 0.3)))
	signs.append({"pos": body.to_global(pos), "text": text})


func _pedestal(body: StaticBody3D, pos: Vector3) -> void:
	Toon.add(body, Toon.cyl(0.7, 0.9, 0.9, 12), Color(0.8, 0.8, 0.85), pos + Vector3(0, 0.45, 0))
	Toon.add(body, Toon.cyl(0.85, 0.85, 0.15, 12), Color(0.9, 0.82, 0.45), pos + Vector3(0, 0.95, 0))
	_collider(body, pos + Vector3(0, 0.5, 0), _cyl_shape(0.85, 1.0))
	spawn_pickup("pearl", 1, body.to_global(pos + Vector3(0, 1.3, 0)))


func _pillar(body: StaticBody3D, pos: Vector3, h: float, broken := false) -> void:
	var stone := Color(0.85, 0.82, 0.74)
	var rot := Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8)) if broken else Vector3.ZERO
	Toon.add(body, Toon.cyl(0.55, 0.6, h, 10), stone, pos + Vector3(0, h * 0.5, 0), rot)
	Toon.add(body, Toon.box(Vector3(1.5, 0.35, 1.5)), stone, pos + Vector3(0, 0.17, 0))
	if not broken:
		Toon.add(body, Toon.box(Vector3(1.5, 0.35, 1.5)), stone, pos + Vector3(0, h, 0))
	_collider(body, pos + Vector3(0, h * 0.5, 0), _cyl_shape(0.6, h))


func _scatter_glass(center: Vector3, r: float, count: int, y := 2.3) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.2, 1.0) * r
		var v := 1 if rng.randf() < 0.75 else 5
		spawn_pickup("glass", v, center + Vector3(cos(a) * d, y, sin(a) * d))


func _gloops(center: Vector3, r: float, count: int, color: Color, size := 1.0) -> void:
	for i in count:
		var a := TAU * i / count + rng.randf_range(-0.3, 0.3)
		var d := rng.randf_range(0.3, 0.55) * r
		spawn_enemy(center + Vector3(cos(a) * d, 3.0, sin(a) * d), center, r * 0.68, color, size)


func _build_islands() -> void:
	# --- Home Isle: lighthouse, hut, dock and the boat.
	var home := _island(Vector3.ZERO, 16.0)
	var lh := Vector3(-6, 1.85, -6)
	for i in 6:
		var c := Color(0.97, 0.95, 0.9) if i % 2 == 0 else Color(0.9, 0.25, 0.22)
		Toon.add(home, Toon.cyl(1.55 - (i + 1) * 0.09, 1.55 - i * 0.09, 1.25, 16), c, lh + Vector3(0, 0.62 + i * 1.25, 0))
	Toon.add(home, Toon.cyl(1.3, 1.3, 0.2, 16), WOOD, lh + Vector3(0, 7.6, 0))
	var lamp := Toon.add(home, Toon.sphere(0.6), Color(1, 0.95, 0.6), lh + Vector3(0, 8.3, 0))
	lamp.material_override = Toon.mat(Color(1, 0.95, 0.6), true, 0.04, Color(1, 0.85, 0.4, 0.8))
	Toon.add(home, Toon.cyl(0.0, 1.2, 1.2, 16), Color(0.9, 0.25, 0.22), lh + Vector3(0, 9.4, 0))
	_collider(home, lh + Vector3(0, 4.5, 0), _cyl_shape(1.55, 9.0))
	var hut := Vector3(6, 1.85, -6)
	Toon.add(home, Toon.box(Vector3(5, 3, 4)), Color(0.98, 0.92, 0.78), hut + Vector3(0, 1.5, 0), Vector3(0, -20, 0))
	var roof := PrismMesh.new()
	roof.size = Vector3(5.8, 1.8, 4.8)
	Toon.add(home, roof, Color(0.92, 0.5, 0.25), hut + Vector3(0, 3.9, 0), Vector3(0, -20, 0))
	Toon.add(home, Toon.box(Vector3(1.1, 1.9, 0.1)), Color(0.45, 0.28, 0.15), hut + Vector3(0.7, 0.95, 2.0), Vector3(0, -20, 0))
	_collider(home, hut + Vector3(0, 1.5, 0), _box_shape(Vector3(5, 3, 4)), Vector3(0, -20, 0))
	# Dock out to the east with the boat moored at the end.
	for i in 7:
		Toon.add(home, Toon.box(Vector3(1.9, 0.15, 2.3)), WOOD, Vector3(15.5 + i * 1.9, 0.75, 0), Vector3(0, 0, rng.randf_range(-1.5, 1.5)))
	for i in 4:
		for s in [-1.0, 1.0]:
			Toon.add(home, Toon.cyl(0.14, 0.14, 3.0, 8), Color(0.45, 0.3, 0.16), Vector3(16 + i * 3.8, -0.6, s * 1.15))
	_collider(home, Vector3(21.2, 0.6, 0), _box_shape(Vector3(13.3, 0.3, 2.3)))
	_sign(home, Vector3(11, 1.85, 2.5),
		"\"Gale Isles Harbour\"\nBoard the boat with E. Hold W to raise the sail, A/D to steer.\nSailing WITH the wind is fastest. Press R to call the wind behind you!")
	_sign(home, Vector3(-2, 1.85, 9),
		"\"Wind Pearls\"\nOne lies to the east, one to the west, one far to the south.\nGloops guard them. Use your sword: click three times for a spin slash!")
	for p in [Vector3(13, 0.7, -6), Vector3(-12, 0.7, 7), Vector3(-13.5, 0.7, -3), Vector3(4, 0.7, 13.5), Vector3(-4, 0.7, -13.5), Vector3(12.5, 0.7, 7.5)]:
		_palm(home, p, rng.randf_range(4.5, 6.5))
	_rock(home, Vector3(-9, 1.85, 3), 1.0)
	_rock(home, Vector3(9, 1.85, -1), 0.7)
	_scatter_glass(Vector3.ZERO, 9.0, 6)

	# --- Breezy Isle (east): hill with a pearl on top.
	var east_c := Vector3(105, 0, -50)
	var east := _island(east_c, 15.0, true)
	_pedestal(east, Vector3(0, 3.8, 0))
	for a in 6:
		var ang := a * TAU / 6.0 + 0.3
		_palm(east, Vector3(cos(ang) * 12.5, 0.7, sin(ang) * 12.5), rng.randf_range(4.5, 6.0))
	_gloops(east_c, 15.0, 4, Color(0.62, 0.35, 0.9))
	_scatter_glass(east_c, 10.0, 5)

	# --- Stone Isle (west): ring of boulders.
	var west_c := Vector3(-110, 0, -40)
	var west := _island(west_c, 13.0)
	for a in 9:
		var ang := a * TAU / 9.0
		if a == 2:
			continue
		_rock(west, Vector3(cos(ang) * 6.5, 1.85, sin(ang) * 6.5), rng.randf_range(1.0, 1.6))
	_rock(west, Vector3(9, 0.7, 8), 2.2)
	_rock(west, Vector3(-10, 0.7, -6), 1.8)
	_pedestal(west, Vector3(0, 1.85, 0))
	_palm(west, Vector3(-9, 0.7, 7))
	_gloops(west_c, 13.0, 4, Color(0.95, 0.45, 0.25))
	spawn_enemy(west_c + Vector3(2.5, 3, 2.5), west_c, 13.0 * 0.68, Color(0.9, 0.3, 0.2), 1.5)
	_scatter_glass(west_c, 8.0, 5)

	# --- Ruin Isle (south): old pillars and a big guardian.
	var south_c := Vector3(25, 0, 140)
	var south := _island(south_c, 18.0, true)
	for a in 8:
		var ang := a * TAU / 8.0
		_pillar(south, Vector3(cos(ang) * 10.5, 1.85, sin(ang) * 10.5), rng.randf_range(2.0, 3.0) if a % 3 == 0 else 4.5, a % 3 == 0)
	_pedestal(south, Vector3(0, 3.8, 0))
	for p in [Vector3(15, 0.7, 5), Vector3(-14, 0.7, 9), Vector3(5, 0.7, -16)]:
		_palm(south, p)
	_gloops(south_c, 18.0, 4, Color(0.2, 0.75, 0.7))
	spawn_enemy(south_c + Vector3(-6, 3, -6), south_c, 18.0 * 0.68, Color(0.75, 0.15, 0.3), 2.2)
	_scatter_glass(south_c, 12.0, 6)

	# --- Little islets dotted around the sea.
	for c in [Vector3(-45, 0, 65), Vector3(60, 0, 45), Vector3(-55, 0, -115), Vector3(145, 0, 50), Vector3(40, 0, -110)]:
		var islet := _island(c, rng.randf_range(4.5, 6.0))
		_palm(islet, Vector3(rng.randf_range(-1.5, 1.5), 1.85, rng.randf_range(-1.5, 1.5)))
		spawn_pickup("glass", 20 if rng.randf() < 0.4 else 5, c + Vector3(2, 2.4, 0))
		spawn_pickup("glass", 1, c + Vector3(-2, 2.4, 1))


func _build_sky_props() -> void:
	var cloud_mat := Toon.mat_unique(Color(1, 1, 1), false)
	cloud_mat.set_shader_parameter("shade_tint", Color(0.75, 0.82, 0.97))
	cloud_mat.set_shader_parameter("emission_color", Color(0.3, 0.3, 0.35, 1.0))
	for i in 18:
		var c := Node3D.new()
		var a := rng.randf() * TAU
		var d := rng.randf_range(60, 420)
		c.position = Vector3(cos(a) * d, rng.randf_range(55, 85), sin(a) * d)
		add_child(c)
		for j in rng.randi_range(4, 7):
			var mi := MeshInstance3D.new()
			mi.mesh = Toon.sphere(1.0, 12, 6)
			mi.material_override = cloud_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var s := rng.randf_range(5, 10)
			mi.scale = Vector3(s * 1.4, s * 0.7, s)
			mi.position = Vector3(rng.randf_range(-14, 14), rng.randf_range(-2, 3), rng.randf_range(-7, 7))
			c.add_child(mi)
		clouds.append(c)
	for i in 6:
		var b := Node3D.new()
		add_child(b)
		Toon.add(b, Toon.sphere(0.25), Color.WHITE, Vector3.ZERO, Vector3.ZERO, Vector3(0.8, 0.8, 2.0))
		Toon.add(b, Toon.cyl(0.0, 0.08, 0.25, 6), Color(1, 0.75, 0.2), Vector3(0, 0, -0.55), Vector3(-90, 0, 0), Vector3.ONE, false)
		var wings: Array[Node3D] = []
		for s in [-1.0, 1.0]:
			var w := Node3D.new()
			w.position = Vector3(0.15 * s, 0.05, 0)
			b.add_child(w)
			Toon.add(w, Toon.box(Vector3(1.1, 0.04, 0.4)), Color.WHITE, Vector3(0.55 * s, 0, 0))
			wings.append(w)
		var center: Vector3 = [Vector3.ZERO, Vector3(105, 0, -50), Vector3(25, 0, 140), Vector3(-110, 0, -40)][i % 4]
		birds.append({"node": b, "wings": wings, "center": center, "r": rng.randf_range(10, 25),
			"h": rng.randf_range(12, 20), "speed": rng.randf_range(0.25, 0.45) * (1 if i % 2 == 0 else -1), "phase": rng.randf() * TAU})


func _spawn_actors() -> void:
	cam_rig = CameraRigScript.new()
	add_child(cam_rig)

	player = PlayerScript.new()
	player.main = self
	player.cam_rig = cam_rig
	player.position = HOME_SPAWN
	add_child(player)

	boat = BoatScript.new()
	boat.main = self
	boat.position = BOAT_DOCK
	boat.heading = -PI / 2.0
	add_child(boat)

	title_target = Node3D.new()
	title_target.position = Vector3(8, 4, 0)
	add_child(title_target)
	cam_rig.target = title_target
	cam_rig.orbit_mode = true
	cam_rig.distance = 38.0
	cam_rig.yaw = 0.6
	cam_rig.snap()


func _build_wind_fx() -> void:
	wind_fx = CPUParticles3D.new()
	wind_fx.amount = 36
	wind_fx.lifetime = 1.2
	wind_fx.local_coords = false
	var m := BoxMesh.new()
	m.size = Vector3(0.04, 2.6, 0.04)
	var mat := Toon.unshaded(Color(1, 1, 1, 0.55), true)
	m.material = mat
	wind_fx.mesh = m
	wind_fx.particle_flag_align_y = true
	wind_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wind_fx.emission_box_extents = Vector3(22, 5, 22)
	wind_fx.direction = wind_dir
	wind_fx.spread = 3.0
	wind_fx.gravity = Vector3.ZERO
	wind_fx.initial_velocity_min = 16.0
	wind_fx.initial_velocity_max = 22.0
	var c := Curve.new()
	c.add_point(Vector2(0, 0))
	c.add_point(Vector2(0.3, 1))
	c.add_point(Vector2(0.7, 1))
	c.add_point(Vector2(1, 0))
	wind_fx.scale_amount_curve = c
	add_child(wind_fx)


# ---------------------------------------------------------------- spawning & effects

func spawn_pickup(kind: String, value: int, pos: Vector3, pop := false) -> void:
	var p := PickupScript.new()
	p.main = self
	p.kind = kind
	p.value = value
	p.position = pos
	add_child(p)
	if pop:
		p.pop_from(pos)


func spawn_enemy(pos: Vector3, home_pos: Vector3, home_r: float, color: Color, size := 1.0) -> void:
	var e := EnemyScript.new()
	e.main = self
	e.player = player
	e.home = home_pos
	e.home_radius = home_r
	e.size = size
	e.color = color
	e.health = int(round(3 * size * size))
	e.damage = 2 if size >= 2.0 else 1
	e.position = pos
	add_child.call_deferred(e)


func enemy_drop(pos: Vector3, size: float) -> void:
	if size >= 2.0:
		for i in 3:
			spawn_pickup("glass", 20, pos, true)
		spawn_pickup("heart", 1, pos, true)
		return
	if player.health < player.max_health and rng.randf() < 0.35:
		spawn_pickup("heart", 1, pos, true)
	else:
		spawn_pickup("glass", 5 if rng.randf() < 0.3 else 1, pos, true)
		if size > 1.2:
			spawn_pickup("glass", 5, pos, true)


func spawn_burst(pos: Vector3, color: Color, count: int, size: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = 0.6
	var m := SphereMesh.new()
	m.radius = size
	m.height = size * 2.0
	m.radial_segments = 6
	m.rings = 3
	m.material = Toon.unshaded(color)
	p.mesh = m
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 8.0
	p.gravity = Vector3(0, -14, 0)
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	p.position = pos
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)


# ---------------------------------------------------------------- game rules

func collect(p: Node) -> void:
	match p.kind:
		"glass":
			glass += p.value
			play_sfx("chime")
		"heart":
			player.heal(2)
			play_sfx("heart")
		"pearl":
			pearls += 1
			play_sfx("pearl")
			hud.flash(Color(1, 1, 1, 0.7), 1.0)
			spawn_burst(p.global_position, Color(0.8, 0.93, 1.0), 40, 0.18)
			if pearls >= PEARLS_TOTAL and not won:
				won = true
				hud.show_message("All three Wind Pearls are yours!\nThe winds of the Gale Isles sing your name.\nThanks for playing! (Sea glass: %d)" % glass, 12.0)
				for i in 6:
					get_tree().create_timer(0.3 * i).timeout.connect(func():
						spawn_burst(player.global_position + Vector3(rng.randf_range(-4, 4), rng.randf_range(4, 8), rng.randf_range(-4, 4)),
							Color.from_hsv(rng.randf(), 0.6, 1.0), 30, 0.15))
			else:
				hud.show_message("You found a Wind Pearl!  (%d / %d)" % [pearls, PEARLS_TOTAL], 4.0)


func on_player_hurt() -> void:
	hud.flash(Color(1, 0.1, 0.1, 0.35), 0.3)
	play_sfx("hurt")


func player_died() -> void:
	if died_timer >= 0.0:
		return
	died_timer = 2.2
	player.controls_enabled = false
	hud.show_message("You were knocked out...", 2.0)


func _respawn() -> void:
	if player.in_boat:
		_leave_boat()
	player.respawn(HOME_SPAWN)
	boat.global_position = BOAT_DOCK
	boat.heading = -PI / 2.0
	boat.speed = 0.0
	player.controls_enabled = true
	cam_rig.yaw = 0.0
	cam_rig.snap()
	hud.flash(Color(1, 1, 1, 1), 1.0)
	hud.show_message("Back on Home Isle. Hearts restored!", 3.0)


func _board_boat() -> void:
	player.in_boat = true
	player.velocity = Vector3.ZERO
	boat.occupied = true
	player.reparent(boat.visual, false)
	player.position = Vector3(0, 0.62, 0.9)
	player.rotation = Vector3.ZERO
	player.visual.rotation = Vector3.ZERO
	player.visual.visible = true
	player.leg_l.rotation.x = 0.0
	player.leg_r.rotation.x = 0.0
	player.arm_r.rotation = Vector3(1.0, 0, 0.2)
	cam_rig.target = boat
	cam_rig.distance = 15.0
	cam_rig.height = 2.5
	cam_rig.auto_follow_heading = true
	play_sfx("pop")


func _leave_boat() -> void:
	var out: Vector3 = boat.global_position + boat.forward() * 3.4 + Vector3.UP * 1.5
	player.reparent(self, false)
	player.global_position = out
	player.rotation = Vector3.ZERO
	player.in_boat = false
	player.facing = boat.forward()
	player.velocity = Vector3.ZERO
	boat.occupied = false
	cam_rig.target = player
	cam_rig.distance = 9.0
	cam_rig.height = 1.6
	cam_rig.auto_follow_heading = false


func _call_wind() -> void:
	wind_dir = boat.forward()
	wind_fx.direction = wind_dir
	wind_cooldown = 1.0
	play_sfx("wind")
	hud.show_message("The wind turns to follow you!", 2.0)


func _process(delta: float) -> void:
	time += delta
	ocean_mat.set_shader_parameter("t", time)
	ring_mat.set_shader_parameter("t", time)
	var focus: Vector3 = cam_rig.global_position
	ocean.global_position = Vector3(snappedf(focus.x, 8.0), 0, snappedf(focus.z, 8.0))
	wind_fx.global_position = focus - wind_dir * 12.0 + Vector3.UP * 2.0
	wind_cooldown = maxf(wind_cooldown - delta, 0.0)

	for c in clouds:
		c.position += wind_dir * 3.0 * delta
		var off := c.position - Vector3(focus.x, c.position.y, focus.z)
		if off.length() > 450.0:
			c.position -= off * 1.9
	for b in birds:
		var ang: float = b.phase + time * b.speed
		var n: Node3D = b.node
		n.position = b.center + Vector3(cos(ang) * b.r, b.h + sin(time * 0.7 + b.phase) * 1.5, sin(ang) * b.r)
		var tangent := Vector3(-sin(ang), 0, cos(ang)) * signf(b.speed)
		n.look_at(n.position + tangent, Vector3.UP)
		n.rotate_object_local(Vector3.FORWARD, 0.3 * signf(b.speed))
		var flap := sin(time * 9.0 + b.phase) * 0.6
		b.wings[0].rotation.z = flap
		b.wings[1].rotation.z = -flap

	if died_timer >= 0.0:
		died_timer -= delta
		if died_timer < 0.0:
			_respawn()

	if state == "play" and died_timer < 0.0:
		_update_interaction()
		if player.in_boat:
			cam_rig.follow_heading = boat.heading
	else:
		hud.set_prompt("")


func _update_interaction() -> void:
	var prompt := ""
	if player.in_boat:
		prompt = "E  Leave boat      R  Call the wind"
		if Input.is_action_just_pressed("interact"):
			_leave_boat()
		elif Input.is_action_just_pressed("wind_call") and wind_cooldown <= 0.0:
			_call_wind()
	else:
		var sign_text := ""
		for s in signs:
			if player.global_position.distance_to(s.pos) < 2.6:
				sign_text = s.text
		if sign_text != "":
			prompt = "E  Read"
			if Input.is_action_just_pressed("interact"):
				hud.show_message(sign_text, 8.0)
		elif player.global_position.distance_to(boat.global_position) < 5.0:
			prompt = "E  Board boat"
			if Input.is_action_just_pressed("interact"):
				_board_boat()
	hud.set_prompt(prompt)


# ---------------------------------------------------------------- audio

func play_swing(hit: bool) -> void:
	play_sfx("hit" if hit else "swing")


func play_sfx(sfx_name: String) -> void:
	if not sfx.has(sfx_name):
		return
	var p := sfx_players[sfx_index]
	sfx_index = (sfx_index + 1) % sfx_players.size()
	p.stream = sfx[sfx_name]
	p.pitch_scale = rng.randf_range(0.93, 1.07)
	p.play()


func _build_audio() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		sfx_players.append(p)
	var rate := 22050
	sfx["swing"] = _wav(_gen_noise_sweep(0.22, 0.05, 0.45, 0.6), rate)
	sfx["wind"] = _wav(_gen_noise_sweep(1.3, 0.02, 0.12, 0.9), rate)
	var hit := PackedFloat32Array()
	for i in int(rate * 0.2):
		var t := float(i) / rate
		hit.append(sin(TAU * 130.0 * t) * exp(-t * 22.0) * 0.8 + randf_range(-1, 1) * exp(-t * 35.0) * 0.5)
	sfx["hit"] = _wav(hit, rate)
	var pop := PackedFloat32Array()
	for i in int(rate * 0.14):
		var t := float(i) / rate
		pop.append(sin(TAU * (300.0 * t + 2500.0 * t * t)) * exp(-t * 14.0) * 0.6)
	sfx["pop"] = _wav(pop, rate)
	sfx["chime"] = _wav(_gen_notes([1318.5, 1760.0], 0.06, 0.4, 0.35), rate)
	sfx["heart"] = _wav(_gen_notes([659.3, 880.0, 1108.7], 0.07, 0.5, 0.35), rate)
	sfx["pearl"] = _wav(_gen_notes([587.3, 740.0, 880.0, 1174.7, 1480.0, 1760.0], 0.11, 1.6, 0.35), rate)
	var hurt := PackedFloat32Array()
	for i in int(rate * 0.28):
		var t := float(i) / rate
		var f := lerpf(420.0, 140.0, t / 0.28)
		hurt.append((1.0 if fmod(t * f, 1.0) < 0.5 else -1.0) * 0.25 * (1.0 - t / 0.28))
	sfx["hurt"] = _wav(hurt, rate)

	# Ocean ambience loop.
	var sea := PackedFloat32Array()
	var b := 0.0
	var n := rate * 6
	for i in n:
		b = b * 0.995 + randf_range(-1, 1) * 0.03
		var t := float(i) / rate
		sea.append(b * (0.55 + 0.45 * sin(TAU * t / 3.0)) * 1.4)
	var sea_p := AudioStreamPlayer.new()
	sea_p.stream = _wav(sea, rate, true)
	sea_p.volume_db = -10.0
	sea_p.autoplay = true
	add_child(sea_p)

	# A little sea-shanty melody loop.
	var music_p := AudioStreamPlayer.new()
	music_p.stream = _wav(_gen_music(), rate, true)
	music_p.volume_db = -15.0
	music_p.autoplay = true
	add_child(music_p)


func _wav(samples: PackedFloat32Array, rate: int, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


func _gen_noise_sweep(length: float, a_min: float, a_max: float, amp: float) -> PackedFloat32Array:
	var rate := 22050
	var out := PackedFloat32Array()
	var y := 0.0
	var n := int(rate * length)
	for i in n:
		var p := float(i) / n
		var env := sin(PI * p)
		var a := lerpf(a_min, a_max, env)
		y += a * (randf_range(-1, 1) - y)
		out.append(y * env * amp * 2.0)
	return out


func _gen_notes(freqs: Array, gap: float, length: float, amp: float) -> PackedFloat32Array:
	var rate := 22050
	var out := PackedFloat32Array()
	out.resize(int(rate * length))
	for k in freqs.size():
		var start := int(k * gap * rate)
		for i in range(start, out.size()):
			var t := float(i - start) / rate
			out[i] += (sin(TAU * freqs[k] * t) + 0.3 * sin(TAU * freqs[k] * 2.0 * t)) * exp(-t * 7.0) * amp
	return out


func _gen_music() -> PackedFloat32Array:
	var rate := 22050
	var beat := 0.42
	# Semitones from D4; -99 is a rest. Two notes per beat.
	var melody := [
		0, 4, 7, 4, 9, 7, 4, 2,   0, 2, 4, 7, 4, 2, 0, -99,
		2, 4, 7, 9, 12, 9, 7, 4,  2, 4, 2, 0, -3, -99, -99, -99,
		0, 4, 7, 4, 9, 7, 12, 9,  7, 9, 7, 4, 2, 4, 7, -99,
		9, 7, 4, 2, 0, 2, 4, 2,   0, -99, -5, -3, 0, -99, -99, -99,
	]
	var bass := [0, 0, 7, 7, 0, 5, 7, 0, 0, 0, 5, 5, 7, 7, 0, 0]
	var total := int(melody.size() * beat * 0.5 * rate)
	var out := PackedFloat32Array()
	out.resize(total)
	for k in melody.size():
		if melody[k] == -99:
			continue
		var f := 293.66 * pow(2.0, melody[k] / 12.0)
		var start := int(k * beat * 0.5 * rate)
		for i in range(start, mini(start + int(rate * 0.6), total)):
			var t := float(i - start) / rate
			out[i] += (sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.0 * t) + 0.1 * sin(TAU * f * 3.0 * t)) * exp(-t * 5.5) * 0.28
	for k in bass.size():
		var f := 73.42 * pow(2.0, bass[k] / 12.0)
		var start := int(k * beat * 2.0 * rate)
		for i in range(start, mini(start + int(rate * beat * 2.0), total)):
			var t := float(i - start) / rate
			out[i] += (sin(TAU * f * t) + 0.5 * sin(TAU * f * 2.0 * t)) * exp(-t * 2.5) * 0.22
	return out
