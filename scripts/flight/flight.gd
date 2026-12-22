extends Node3D
## A piloting leg between worlds: a running dogfight down the lane, a jump to lightspeed and an arrival.
## Raiders swing in ahead of the Kestrel and fire back; the twin guns (fire) shoot them down, with a
## little aim help toward whatever is nearest the crosshair. Steer to dodge their bolts and the debris.
## The last stretch is blocked by a gunship with three turrets. The hull never fails outright: if it runs
## dry the emergency shield kicks in, but the tally at the end shows how the run went.
## Leg "verdance" flies Verdance -> Port Halcyon and lands there. Leg "halcyon" flies
## Port Halcyon -> Tessaly and lands there. Leg "tessaly" flies through the Veil to Solenne and
## lands there. Leg "solenne" follows the seventh Veil lane to Embrys and lands there. Leg "embrys"
## follows the deep lane to Oriel and lands there. Leg "oriel" follows the Cradle's heading to Kaldra,
## the Builders' foundry, and lands there. Leg "kaldra" follows the Builders' map off the edge of the
## charts to Meridian and lands there. Leg "meridian" follows the Lantern's heading to Seren, the
## Makers' garden, and lands there. Leg "seren" flies home from Seren to Verdance and lands at Haven Falls.

const SPEED := 62.0
const COURSE_LEN := 22 * 130.0
const BOUNDS := Vector2(16.0, 9.0)
const SHOT_SPEED := 190.0
const BOLT_SPEED := 28.0
const WAVES := [[260.0, 3], [820.0, 3], [1380.0, 4], [1900.0, 2]]
const GUNSHIP_AT := 2150.0

var ship: Node3D
var cam: Camera3D
var rocks: Array = []         # [node, radius]
var raiders: Array = []       # {node, x, y, ahead, tx, ty, ta, hp, fire_t, retarget_t, life, dead, leaving}
var shots: Array = []         # {node, x, y, ahead, vx, vy}
var bolts: Array = []         # {node, x, y, ahead, vx, vy}
var gunship: Dictionary = {}
var dust: MultiMeshInstance3D
var dust_pos: Array[Vector3] = []
var ui: CanvasLayer
var info: Label
var crosshair: Label
var center_label: Label
var fade: ColorRect
var planet: MeshInstance3D

var steer := Vector2.ZERO
var pos2 := Vector2.ZERO
var dist := 0.0
var hull := 100.0
var downed := 0
var spawned := 0
var shield_resets := 0
var turrets_down := 0
var bumps := 0
var state := "intro"
var _t := 0.0
var _shake := 0.0
var _speed := SPEED
var _gun_cd := 0.0
var _gun_side := 1
var _wave_i := 0
var _invuln := 0.0
var _hurt_flash := 0.0
var _said := {}
var leg := "verdance"
var board_legs := ["kaldra", "meridian", "seren"]

func _ready() -> void:
	Game.in_menu = false
	get_tree().paused = false
	leg = Game.flags.get("flight_leg", "verdance")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_build_space()
	_build_ship()
	_build_course()
	_build_ui()
	Sfx.start_ambience("space")
	Sfx.set_music("battle")
	if leg == "seren":
		_say("Pip", "Clear of Seren. Crane's in Korr's brig and the Makers gave us a heading home. And Board stragglers want a word. Guns hot.")
	elif leg == "meridian":
		_say("Pip", "Clear of Meridian. The Lantern's lit behind us and the road goes on - through a Board picket line. Guns hot.")
	elif leg == "kaldra":
		_say("Pip", "Clear of Kaldra. The flak's down, but Board fighters are coming up after us. Guns hot.")
	elif leg == "oriel":
		_say("Pip", "Clear of Oriel. Vance is in Korr's brig, but his interceptors didn't get the memo. Guns hot.")
	elif leg == "embrys":
		_say("Pip", "Clear of Embrys. Krell raiders hiding in the slag cloud. Guns hot, Jax.")
	elif leg == "solenne":
		_say("Pip", "Clear of Solenne. Vance is running for the Veil and he's left his escort behind to slow us down. Guns hot.")
	elif leg == "tessaly":
		_say("Pip", "Clear of Tessaly. Krell scouts in the ice debris between us and the Veil. Guns hot.")
	elif leg == "halcyon":
		_say("Pip", "Clear of Halcyon's traffic lanes. Krell raiders are waiting in the old freighter wreck. Guns hot.")
	else:
		_say("Pip", "Atmosphere cleared. And company: Krell raiders, coming in ahead! The guns are yours, Jax - fire to shoot, steer to dodge.")
	_t = 0.0

func _build_space() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.015, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.4, 0.55)
	env.ambient_light_energy = 0.6
	env.glow_enabled = true
	env.glow_intensity = 1.0
	env.glow_bloom = 0.15
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.9, 0.8)
	sun.light_energy = 1.4
	sun.rotation_degrees = Vector3(-30, 40, 0)
	add_child(sun)
	# Stars on a large sphere that follows the camera
	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	stars.use_colors = true
	var qm := SphereMesh.new()
	qm.radius = 1.0
	qm.height = 2.0
	qm.radial_segments = 4
	qm.rings = 2
	stars.mesh = qm
	stars.instance_count = 1400
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in stars.instance_count:
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		var s := rng.randf_range(0.6, 2.2)
		stars.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), d * 800.0))
		stars.set_instance_color(i, Color(1, 1, 1).lerp(Color(0.6, 0.8, 1.0) if i % 2 == 0 else Color(1.0, 0.8, 0.6), rng.randf()))
	var smi := MultiMeshInstance3D.new()
	smi.multimesh = stars
	var star_mat := StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.vertex_color_use_as_albedo = true
	star_mat.emission_enabled = true
	star_mat.emission = Color(1, 1, 1)
	star_mat.emission_energy_multiplier = 1.5
	smi.material_override = star_mat
	smi.name = "Stars"
	add_child(smi)
	# Verdance below and behind, its gas giant to the side
	var verd := MeshInstance3D.new()
	var vm := SphereMesh.new()
	vm.radius = 380.0
	vm.height = 760.0
	verd.mesh = vm
	var vmat := ShaderMaterial.new()
	vmat.shader = preload("res://shaders/planet.gdshader")
	vmat.set_shader_parameter("color_a", Color(0.2, 0.55, 0.25))
	vmat.set_shader_parameter("color_b", Color(0.15, 0.4, 0.5))
	vmat.set_shader_parameter("bands", 5.0)
	vmat.set_shader_parameter("light_dir", Vector3(0.5, 0.6, -0.4))
	verd.material_override = vmat
	verd.position = Vector3(0, -520, 250)
	verd.name = "Verdance"
	if leg == "halcyon":
		vmat.set_shader_parameter("color_a", Color(0.3, 0.55, 0.95))
		vmat.set_shader_parameter("color_b", Color(0.95, 0.8, 0.6))
	elif leg == "tessaly":
		vmat.set_shader_parameter("color_a", Color(0.85, 0.92, 1.0))
		vmat.set_shader_parameter("color_b", Color(0.55, 0.7, 0.9))
	elif leg == "solenne":
		vmat.set_shader_parameter("color_a", Color(0.95, 0.7, 0.4))
		vmat.set_shader_parameter("color_b", Color(0.8, 0.45, 0.3))
	elif leg == "embrys":
		vmat.set_shader_parameter("color_a", Color(0.2, 0.15, 0.15))
		vmat.set_shader_parameter("color_b", Color(1.0, 0.45, 0.15))
	elif leg == "oriel":
		vmat.set_shader_parameter("color_a", Color(0.25, 0.75, 0.8))
		vmat.set_shader_parameter("color_b", Color(0.95, 0.92, 1.0))
	elif leg == "kaldra":
		vmat.set_shader_parameter("color_a", Color(0.45, 0.25, 0.2))
		vmat.set_shader_parameter("color_b", Color(0.95, 0.65, 0.35))
	elif leg == "meridian":
		vmat.set_shader_parameter("color_a", Color(0.3, 0.25, 0.5))
		vmat.set_shader_parameter("color_b", Color(1.0, 0.78, 0.42))
	elif leg == "seren":
		vmat.set_shader_parameter("color_a", Color(0.3, 0.55, 0.92))
		vmat.set_shader_parameter("color_b", Color(0.9, 0.95, 1.0))
	add_child(verd)
	planet = MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 150.0
	hm.height = 300.0
	planet.mesh = hm
	var hmat := ShaderMaterial.new()
	hmat.shader = preload("res://shaders/planet.gdshader")
	hmat.set_shader_parameter("color_a", Color(0.25, 0.55, 0.95))
	hmat.set_shader_parameter("color_b", Color(0.9, 0.95, 1.0))
	hmat.set_shader_parameter("bands", 6.0)
	if leg == "halcyon":
		hmat.set_shader_parameter("color_a", Color(0.7, 0.85, 0.95))
		hmat.set_shader_parameter("color_b", Color(0.6, 0.55, 0.85))
		hmat.set_shader_parameter("bands", 9.0)
	elif leg == "tessaly":
		hmat.set_shader_parameter("color_a", Color(0.98, 0.72, 0.38))
		hmat.set_shader_parameter("color_b", Color(0.85, 0.45, 0.25))
		hmat.set_shader_parameter("bands", 4.0)
	elif leg == "solenne":
		hmat.set_shader_parameter("color_a", Color(0.25, 0.18, 0.17))
		hmat.set_shader_parameter("color_b", Color(1.0, 0.45, 0.12))
		hmat.set_shader_parameter("bands", 7.0)
	elif leg == "embrys":
		hmat.set_shader_parameter("color_a", Color(0.2, 0.7, 0.8))
		hmat.set_shader_parameter("color_b", Color(0.95, 0.9, 1.0))
		hmat.set_shader_parameter("bands", 5.0)
	elif leg == "oriel":
		hmat.set_shader_parameter("color_a", Color(0.95, 0.8, 0.45))
		hmat.set_shader_parameter("color_b", Color(0.55, 0.4, 0.85))
		hmat.set_shader_parameter("bands", 3.0)
	elif leg == "kaldra":
		hmat.set_shader_parameter("color_a", Color(0.3, 0.26, 0.5))
		hmat.set_shader_parameter("color_b", Color(1.0, 0.75, 0.38))
		hmat.set_shader_parameter("bands", 2.0)
	elif leg == "meridian":
		hmat.set_shader_parameter("color_a", Color(0.45, 0.8, 0.62))
		hmat.set_shader_parameter("color_b", Color(0.92, 0.95, 1.0))
		hmat.set_shader_parameter("bands", 8.0)
	elif leg == "seren":
		hmat.set_shader_parameter("color_a", Color(0.35, 0.65, 0.4))
		hmat.set_shader_parameter("color_b", Color(0.3, 0.5, 0.9))
		hmat.set_shader_parameter("bands", 5.0)
	planet.material_override = hmat
	planet.visible = false
	add_child(planet)
	# Speed dust
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.05, 1.6)
	mm.mesh = bm
	mm.instance_count = 300
	for i in mm.instance_count:
		dust_pos.append(Vector3(rng.randf_range(-40, 40), rng.randf_range(-25, 25), rng.randf_range(-150, 20)))
	dust = MultiMeshInstance3D.new()
	dust.multimesh = mm
	dust.material_override = Build.glow(Color(0.7, 0.85, 1.0, 0.6), 1.2)
	add_child(dust)

func _build_ship() -> void:
	ship = Node3D.new()
	add_child(ship)
	var model := Structures.ship(ship, Vector3(0, -2.2 * 0.35, 0), 180.0)
	model.scale = Vector3.ONE * 0.35
	Structures.ship_landed(model, false)
	model.get_meta("body").get_node("Smoke").queue_free()
	for side in [-1, 1]:
		var flame := Build.cyl(ship, 0.25, 2.2, Build.glow(Color(0.35, 0.85, 1.0, 0.8), 4.0), Vector3(0.945 * side, 0.28, 2.75), Vector3(90, 0, 0), 0.02)
		flame.name = "Flame%d" % side
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.light_color = Color(0.4, 0.85, 1.0)
	l.light_energy = 2.0
	l.omni_range = 8.0
	l.position = Vector3(0, 0, 3)
	ship.add_child(l)
	cam = Camera3D.new()
	cam.far = 2000.0
	cam.fov = 62.0
	add_child(cam)

func _faction_color() -> Color:
	return Color(1.0, 0.78, 0.2) if leg in board_legs else Color(1.0, 0.3, 0.2)

func _build_course() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = {"verdance": 404, "halcyon": 505, "tessaly": 606, "solenne": 707, "embrys": 808, "oriel": 909, "kaldra": 1010, "meridian": 1111, "seren": 1212}.get(leg, 404)
	var rock_mat := Build.mat(Color(0.45, 0.42, 0.4), 0.95)
	var ice_mat := Build.mat(Color(0.75, 0.85, 0.95), 0.4)
	for i in 80:
		var z := rng.randf_range(-COURSE_LEN, -80.0)
		var p := Vector3(rng.randf_range(-BOUNDS.x - 6, BOUNDS.x + 6), rng.randf_range(-BOUNDS.y - 4, BOUNDS.y + 4), z)
		var radius := rng.randf_range(0.8, 2.4)
		var rock := Build.sphere(self, radius, ice_mat if i % 4 == 0 else rock_mat, p, Vector3(rng.randf_range(0.8, 1.3), rng.randf_range(0.7, 1.1), rng.randf_range(0.8, 1.3)), 7)
		rock.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, 0)
		rocks.append([rock, radius])

func _raider_model() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var fc := _faction_color()
	var hull_m := Build.mat(Color(0.18, 0.19, 0.22), 0.5, 0.6)
	var paint := Build.mat(fc, 0.5, 0.3)
	Build.box(root, Vector3(0.9, 0.55, 3.0), hull_m, Vector3.ZERO)
	Build.box(root, Vector3(0.95, 0.2, 1.6), paint, Vector3(0, 0.3, 0.3))
	Build.sphere(root, 0.4, Build.glow(Color(0.4, 0.9, 1.0), 1.5), Vector3(0, 0.3, -0.7), Vector3(1, 0.7, 1.4))
	for side in [-1, 1]:
		Build.box(root, Vector3(2.0, 0.12, 1.3), paint, Vector3(1.3 * side, -0.05, 0.6), Vector3(0, 0, -12 * side))
		Build.box(root, Vector3(0.18, 0.7, 0.9), hull_m, Vector3(2.25 * side, 0.15, 0.8))
		Build.cyl(root, 0.16, 0.9, hull_m, Vector3(0.7 * side, -0.25, -1.3), Vector3(90, 0, 0))
	var eng := Build.sphere(root, 0.35, Build.glow(fc, 4.0), Vector3(0, 0, 1.55), Vector3(1, 1, 0.5))
	eng.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.scale = Vector3.ONE * 2.4
	return root

func _target_tag() -> Label:
	var l := Label.new()
	l.text = "[    ]"
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 5)
	l.visible = false
	ui.add_child(l)
	return l

func _place_tag(l: Label, at: Vector3) -> void:
	l.visible = not cam.is_position_behind(at) and state == "fly"
	if l.visible:
		l.position = cam.unproject_position(at) - l.size * 0.5

func _spawn_wave(n: int) -> void:
	for k in n:
		var x := randf_range(-BOUNDS.x + 2, BOUNDS.x - 2)
		var y := randf_range(-BOUNDS.y + 1, BOUNDS.y - 1)
		var r := {"node": _raider_model(), "x": x * 2.0, "y": y + 14.0, "ahead": 240.0 + k * 24.0, "tx": x, "ty": y,
			"ta": randf_range(22.0, 32.0), "hp": 3, "tag": _target_tag(), "fire_t": randf_range(1.6, 2.6) + k * 0.6, "retarget_t": 2.5, "life": 0.0, "dead": false, "leaving": false}
		raiders.append(r)
		spawned += 1
	if not _said.has("first_wave"):
		_said["first_wave"] = true
	else:
		_say("Pip", ["More of them, dead ahead!", "Another wing coming in!", "Here they come again!"].pick_random())

func _spawn_gunship() -> void:
	var root := Node3D.new()
	add_child(root)
	var fc := _faction_color()
	var hull_m := Build.mat(Color(0.22, 0.23, 0.27), 0.45, 0.7)
	var paint := Build.mat(fc, 0.5, 0.3)
	Build.box(root, Vector3(26.0, 4.0, 14.0), hull_m, Vector3(0, 6.0, 0))
	Build.box(root, Vector3(18.0, 2.0, 10.0), paint, Vector3(0, 8.6, 0))
	Build.box(root, Vector3(6.0, 3.0, 22.0), hull_m, Vector3(0, 5.0, -4.0))
	for side in [-1, 1]:
		Build.box(root, Vector3(4.0, 8.0, 10.0), hull_m, Vector3(15.0 * side, 4.0, 2.0))
		Build.sphere(root, 1.6, Build.glow(fc, 4.0), Vector3(15.0 * side, 4.0, 7.2), Vector3(1, 1, 0.6))
	Build.label(root, "BOARD PICKET" if leg in board_legs else "KRELL GUNSHIP", Vector3(0, 13.0, 0), fc, 160)
	var turrets: Array = []
	for t in [Vector2(-9.0, 2.6), Vector2(9.0, 2.6), Vector2(0.0, -1.0)]:
		var tp: Vector2 = t
		var tn := Node3D.new()
		root.add_child(tn)
		tn.position = Vector3(tp.x, tp.y, 7.6)
		Build.sphere(tn, 1.5, hull_m, Vector3.ZERO)
		var eye := Build.sphere(tn, 0.9, Build.glow(Color(1.0, 0.25, 0.15), 5.0), Vector3(0, 0, 0.9), Vector3(1, 1, 0.5))
		Build.cyl(tn, 0.3, 2.4, hull_m, Vector3(0, 0, 1.6), Vector3(90, 0, 0))
		turrets.append({"node": tn, "eye": eye, "x": tp.x, "y": tp.y + 1.0, "hp": 6, "dead": false, "fire_t": 1.5 + turrets.size() * 0.7})
	root.scale = Vector3.ONE * 1.6
	for t in turrets:
		var tp2: Vector3 = (t["node"] as Node3D).position * 1.6
		t["x"] = tp2.x
		t["y"] = tp2.y - 5.0
		t["tag"] = _target_tag()
	gunship = {"node": root, "ahead": 320.0, "turrets": turrets, "done": false, "y": 1.0}
	_say("Pip", "Big one blocking the lane! Three turrets on its nose - knock them out!")

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	info = Label.new()
	info.add_theme_font_size_override("font_size", 22)
	info.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	info.add_theme_constant_override("outline_size", 6)
	info.position = Vector2(40, 30)
	ui.add_child(info)
	crosshair = Label.new()
	crosshair.text = "+"
	crosshair.add_theme_font_size_override("font_size", 34)
	crosshair.add_theme_color_override("font_color", Color(0.5, 0.95, 1.0))
	crosshair.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	crosshair.add_theme_constant_override("outline_size", 6)
	ui.add_child(crosshair)
	center_label = Label.new()
	center_label.add_theme_font_size_override("font_size", 26)
	center_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	center_label.add_theme_constant_override("outline_size", 8)
	center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	center_label.custom_minimum_size = Vector2(1100, 0)
	center_label.position = Vector2(-550, -190)
	ui.add_child(center_label)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)
	create_tween().tween_property(fade, "color:a", 0.0, 1.2)

func _say(speaker: String, text: String) -> void:
	center_label.text = "%s: %s" % [speaker, text]
	center_label.modulate.a = 1.0
	var t := center_label.create_tween()
	t.tween_interval(3.0 + text.length() * 0.04)
	t.tween_property(center_label, "modulate:a", 0.0, 0.8)

func _unhandled_input(event: InputEvent) -> void:
	if state == "fly" or state == "intro":
		if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			steer += Vector2(event.relative.x, event.relative.y) * 0.004 * Game.mouse_sensitivity
			steer = steer.limit_length(1.0)
	if event.is_action_pressed("pause") and state != "end":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED

func _process(delta: float) -> void:
	_t += delta
	match state:
		"intro", "fly":
			_fly(delta)
			if state == "intro" and _t > 2.0:
				state = "fly"
		"jump":
			_jump(delta)
		"arrive":
			_arrive(delta)
	_update_dust(delta)
	_update_camera(delta)
	var stars: Node3D = get_node("Stars")
	stars.global_position = cam.global_position

func _hostile_pos(x: float, y: float, ahead: float) -> Vector3:
	return Vector3(x, y, -dist - ahead)

func _hurt(amount: float, at: Vector3) -> void:
	if _invuln > 0.0:
		return
	hull -= amount
	_shake = 0.8
	_hurt_flash = 1.0
	_invuln = 0.3
	FX.sparks(at, Color(1.0, 0.7, 0.3), 10, 6.0)
	Sfx.play("hurt", -4.0, 0.8)
	if hull <= 0.0:
		hull = 60.0
		shield_resets += 1
		_invuln = 2.0
		FX.ring(ship.global_position, Color(0.4, 0.9, 1.0), 6.0, 0.5)
		Sfx.play("shield", 0.0, 1.2)
		_say("Pip", "Emergency shield! That's the spare one, Jax. Fly like you mean it!")
	elif not _said.has("first_hit"):
		_said["first_hit"] = true
		_say("Pip", "We're hit! Keep moving - their bolts go where we were, not where we're going.")

func _fly(delta: float) -> void:
	var key := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	var input := key + look
	steer = steer.lerp(Vector2.ZERO, clamp(delta * 1.5, 0.0, 1.0))
	var total := (input + steer).limit_length(1.0)
	var move := Vector2(total.x, -total.y * (-1.0 if Game.invert_y else 1.0))
	pos2 += move * 18.0 * delta
	pos2.x = clamp(pos2.x, -BOUNDS.x, BOUNDS.x)
	pos2.y = clamp(pos2.y, -BOUNDS.y, BOUNDS.y)
	var boost := Input.is_action_pressed("sprint")
	_speed = lerp(_speed, SPEED * (1.35 if boost else 1.0), clamp(delta * 2.0, 0.0, 1.0))
	dist += _speed * delta
	_invuln = maxf(0.0, _invuln - delta)
	_hurt_flash = maxf(0.0, _hurt_flash - delta * 3.0)
	ship.position = Vector3(pos2.x, pos2.y, -dist)
	ship.rotation = Vector3(move.y * 0.25, 0, -move.x * 0.55)
	for side in [-1, 1]:
		var f: Node3D = ship.get_node("Flame%d" % side)
		f.scale = Vector3(1, 1.0 + (0.6 if boost else 0.0) + sin(_t * 40.0 + side) * 0.15, 1)
	if state == "fly":
		while _wave_i < WAVES.size() and dist > WAVES[_wave_i][0]:
			_spawn_wave(WAVES[_wave_i][1])
			_wave_i += 1
		if gunship.is_empty() and dist > GUNSHIP_AT:
			_spawn_gunship()
		# Guns
		_gun_cd -= delta
		if Input.is_action_pressed("fire") and _gun_cd <= 0.0 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_fire_guns()
	_update_raiders(delta)
	_update_gunship(delta)
	_update_shots(delta)
	_update_bolts(delta)
	# Rocks
	for rk in rocks:
		var node: MeshInstance3D = rk[0]
		if not node.visible:
			continue
		node.rotate_y(delta * 0.3)
		if node.global_position.distance_to(ship.global_position) < rk[1] + 1.4:
			node.visible = false
			bumps += 1
			FX.explosion(node.global_position, 3.0, Color(0.8, 0.7, 0.6))
			_hurt(12.0, node.global_position)
	var bar := ""
	for k in 10:
		bar += "|" if hull > k * 10.0 else "."
	info.text = "HULL  %s  %d%%      RAIDERS DOWN  %d / %d\nWASD or mouse to steer   |   Left mouse to fire   |   Shift to boost" % [bar, int(hull), downed, spawned]
	info.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4).lerp(Color.WHITE, 1.0 - _hurt_flash) if hull > 30.0 else Color(1.0, 0.4, 0.35))
	var aim := cam.unproject_position(ship.global_position + Vector3(0, 0.3, -40.0))
	crosshair.position = aim - crosshair.size * 0.5
	if dist > COURSE_LEN + 80.0:
		_finish_run()

func _fire_guns() -> void:
	_gun_cd = 0.14
	_gun_side = -_gun_side
	var sx := pos2.x + 0.9 * _gun_side
	var sy := pos2.y
	# A little aim help toward whatever hostile is nearest the line of fire
	var best := Vector3.ZERO
	var best_d := 6.0
	for r in raiders:
		if r["dead"] or r["ahead"] > 220.0:
			continue
		var d: float = Vector2(r["x"] - pos2.x, r["y"] - pos2.y).length() - r["ahead"] * 0.02
		if d < best_d:
			best_d = d
			best = Vector3(r["x"], r["y"], r["ahead"])
	if not gunship.is_empty() and not gunship["done"]:
		for t in gunship["turrets"]:
			if t["dead"]:
				continue
			var d2: float = Vector2(t["x"] - pos2.x, gunship["y"] + t["y"] - pos2.y).length() - 1.0
			if d2 < best_d:
				best_d = d2
				best = Vector3(t["x"], gunship["y"] + t["y"], gunship["ahead"] - 12.2)
	var vx := 0.0
	var vy := 0.0
	if best != Vector3.ZERO:
		var tt: float = best.z / SHOT_SPEED
		vx = (best.x - sx) / tt
		vy = (best.y - sy) / tt
	var bolt := Build.box(self, Vector3(0.12, 0.12, 2.2), Build.glow(Color(0.45, 0.95, 1.0), 5.0), _hostile_pos(sx, sy, 2.0))
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shots.append({"node": bolt, "x": sx, "y": sy, "ahead": 2.0, "vx": vx, "vy": vy})
	Sfx.play("blaster", -10.0, 1.3)

func _update_shots(delta: float) -> void:
	for sh in shots.duplicate():
		var prev: float = sh["ahead"]
		sh["ahead"] += SHOT_SPEED * delta
		sh["x"] += sh["vx"] * delta
		sh["y"] += sh["vy"] * delta
		var node: Node3D = sh["node"]
		node.position = _hostile_pos(sh["x"], sh["y"], sh["ahead"])
		var hit := false
		for r in raiders:
			if r["dead"] or r["ahead"] < prev - 3.0 or r["ahead"] > sh["ahead"] + 3.0:
				continue
			if Vector2(r["x"] - sh["x"], r["y"] - sh["y"]).length() < 2.4:
				hit = true
				_hit_raider(r)
				break
		if not hit and not gunship.is_empty() and not gunship["done"] and gunship["ahead"] - 12.2 >= prev - 3.0 and gunship["ahead"] - 12.2 <= sh["ahead"] + 3.0:
			for t in gunship["turrets"]:
				if not t["dead"] and Vector2(t["x"] - sh["x"], gunship["y"] + t["y"] - sh["y"]).length() < 2.2:
					hit = true
					_hit_turret(t)
					break
		if hit or sh["ahead"] > 320.0:
			node.queue_free()
			shots.erase(sh)

func _hit_raider(r: Dictionary) -> void:
	r["hp"] -= 1
	var at: Vector3 = _hostile_pos(r["x"], r["y"], r["ahead"])
	FX.sparks(at, Color(1.0, 0.8, 0.4), 6, 5.0)
	if r["hp"] <= 0:
		r["dead"] = true
		downed += 1
		FX.explosion(at, 4.5, _faction_color())
		Sfx.play_at("explode", at, -2.0, 1.2)
		(r["node"] as Node3D).queue_free()
		(r["tag"] as Label).queue_free()
		if downed == 1:
			_say("Jax", "Got one!")

func _hit_turret(t: Dictionary) -> void:
	t["hp"] -= 1
	var tn: Node3D = t["node"]
	FX.sparks(tn.global_position, Color(1.0, 0.8, 0.4), 6, 5.0)
	if t["hp"] <= 0:
		t["dead"] = true
		turrets_down += 1
		FX.explosion(tn.global_position, 4.0, Color(1.0, 0.6, 0.3))
		Sfx.play_at("explode", tn.global_position, 0.0, 0.9)
		(t["eye"] as MeshInstance3D).material_override = Build.mat(Color(0.1, 0.1, 0.1), 0.9)
		if turrets_down >= 3:
			gunship["done"] = true
			_say("Pip", "All three turrets down! It's drifting out of the lane - go, go!")
			var root: Node3D = gunship["node"]
			FX.explosion(root.global_position + Vector3(0, 6, 7), 10.0, Color(1.0, 0.6, 0.3))

func _update_raiders(delta: float) -> void:
	for r in raiders:
		if r["dead"]:
			continue
		r["life"] += delta
		var node: Node3D = r["node"]
		if r["leaving"] or state != "fly":
			r["ahead"] += 70.0 * delta
			r["y"] += 10.0 * delta
			if r["ahead"] > 400.0:
				r["dead"] = true
				node.queue_free()
				(r["tag"] as Label).queue_free()
				continue
		else:
			r["retarget_t"] -= delta
			if r["retarget_t"] <= 0.0:
				r["retarget_t"] = randf_range(1.6, 2.8)
				r["tx"] = randf_range(-BOUNDS.x + 1, BOUNDS.x - 1)
				r["ty"] = randf_range(-BOUNDS.y + 2, BOUNDS.y)
			r["x"] = move_toward(r["x"], r["tx"], 9.0 * delta)
			r["y"] = move_toward(r["y"], r["ty"], 7.0 * delta)
			r["ahead"] = move_toward(r["ahead"], r["ta"], 90.0 * delta)
			if r["ahead"] < 110.0:
				r["fire_t"] -= delta
				if r["fire_t"] <= 0.0:
					r["fire_t"] = randf_range(2.8, 3.8) if leg == "verdance" else randf_range(2.2, 3.2)
					_fire_bolt(r["x"], r["y"] - 0.2, r["ahead"] - 2.0)
			if r["life"] > 12.0:
				r["leaving"] = true
		node.position = _hostile_pos(r["x"], r["y"], r["ahead"])
		node.rotation = Vector3(0, PI, sin(r["life"] * 2.0) * 0.3 + (r["tx"] - r["x"]) * 0.05)
		_place_tag(r["tag"], node.position)

func _update_gunship(delta: float) -> void:
	if gunship.is_empty():
		return
	var root: Node3D = gunship["node"]
	if gunship["done"] or state != "fly":
		for t in gunship["turrets"]:
			(t["tag"] as Label).visible = false
		gunship["ahead"] -= 25.0 * delta
		gunship["y"] -= 14.0 * delta
		root.rotation.z += delta * 0.3
	else:
		gunship["ahead"] = move_toward(gunship["ahead"], 62.0, 120.0 * delta)
		for t in gunship["turrets"]:
			if t["dead"]:
				(t["tag"] as Label).visible = false
				continue
			var tn: Node3D = t["node"]
			_place_tag(t["tag"], tn.global_position)
			tn.look_at(ship.global_position, Vector3.UP, true)
			t["fire_t"] -= delta
			if t["fire_t"] <= 0.0 and gunship["ahead"] < 140.0:
				t["fire_t"] = randf_range(1.6, 2.4)
				_fire_bolt(t["x"], gunship["y"] + t["y"], gunship["ahead"] - 13.0)
	root.position = _hostile_pos(0.0, gunship["y"], gunship["ahead"]) + Vector3(0, -5.0, 0)

func _fire_bolt(x: float, y: float, ahead: float) -> void:
	var tt := ahead / BOLT_SPEED
	var b := Build.sphere(self, 0.45, Build.glow(Color(1.0, 0.35, 0.2), 6.0), _hostile_pos(x, y, ahead))
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolts.append({"node": b, "x": x, "y": y, "ahead": ahead, "vx": (pos2.x - x) / tt, "vy": (pos2.y - y) / tt})
	Sfx.play("phaser", -14.0, 0.6)

func _update_bolts(delta: float) -> void:
	for b in bolts.duplicate():
		b["ahead"] -= BOLT_SPEED * delta
		b["x"] += b["vx"] * delta
		b["y"] += b["vy"] * delta
		var node: Node3D = b["node"]
		node.position = _hostile_pos(b["x"], b["y"], b["ahead"])
		if b["ahead"] <= 0.0:
			if state == "fly" and Vector2(b["x"] - pos2.x, b["y"] - pos2.y).length() < 1.8:
				_hurt(9.0, node.global_position)
			node.queue_free()
			bolts.erase(b)

func _finish_run() -> void:
	state = "jump"
	_t = 0.0
	crosshair.visible = false
	for b in bolts:
		(b["node"] as Node3D).queue_free()
	bolts.clear()
	var bonus := downed * 15 + turrets_down * 20 + (60 if turrets_down >= 3 else 0)
	if bonus > 0:
		Game.add_credits(bonus)
	var verdict: String = "Clean flying." if shield_resets == 0 and hull > 60.0 else ("We'll need a patch job." if shield_resets == 0 else "Let's not tell Rina about the shield.")
	_say("Jax", "Lane's clear. Punch it, Pip.")
	var t := get_tree().create_timer(2.0)
	t.timeout.connect(func():
		if is_inside_tree():
			_say("Pip", "Raiders down: %d of %d. Turrets: %d of 3. Hull at %d%%. %s  (+%d credits salvage)" % [downed, spawned, turrets_down, int(hull), verdict, bonus]))
	Sfx.play("engine", 0.0, 1.4)

func _jump(delta: float) -> void:
	_speed = lerp(_speed, 900.0, clamp(delta * 1.2, 0.0, 1.0))
	dist += _speed * delta
	ship.position = Vector3(lerp(ship.position.x, 0.0, delta * 2.0), lerp(ship.position.y, 0.0, delta * 2.0), -dist)
	ship.rotation = ship.rotation.lerp(Vector3.ZERO, delta * 3.0)
	dust.multimesh.mesh.size = Vector3(0.05, 0.05, 1.6 + _speed * 0.05)
	cam.fov = lerp(cam.fov, 110.0, delta * 2.0)
	_shake = 0.3
	if _t > 3.5:
		fade.color = Color(1, 1, 1, 0)
		var t := create_tween()
		t.tween_property(fade, "color:a", 1.0, 0.4)
		t.tween_callback(_begin_arrival)
		t.tween_property(fade, "color:a", 0.0, 1.5)
		state = "jumping"

func _begin_arrival() -> void:
	state = "arrive"
	_t = 0.0
	_speed = 30.0
	cam.fov = 62.0
	dust.multimesh.mesh.size = Vector3(0.05, 0.05, 1.6)
	for r in raiders:
		if not r["dead"]:
			(r["node"] as Node3D).visible = false
	for sh in shots:
		(sh["node"] as Node3D).visible = false
	if not gunship.is_empty():
		(gunship["node"] as Node3D).visible = false
	Sfx.set_music("")
	for rk in rocks:
		rk[0].visible = false
	get_node("Verdance").visible = false
	planet.visible = true
	planet.global_position = ship.global_position + Vector3(60, -40, -700)
	if leg == "halcyon":
		_say("Pip", "Tessaly. Ice, more ice, and - according to the Archive - whatever the Veil-builders left under it.")
		return
	if leg == "tessaly":
		planet.scale = Vector3.ONE * 1.4
		_say("Pip", "We're through the Veil. Every chart we own just ran out - and there's a planet out here. A sunny one.")
		return
	if leg == "solenne":
		planet.scale = Vector3.ONE * 1.3
		_say("Pip", "End of lane seven. One planet, and it's on fire. Mostly. The bits that aren't on fire are about to be.")
		return
	if leg == "embrys":
		planet.scale = Vector3.ONE * 1.6
		_say("Pip", "End of the deep lane. One planet. It's glowing. Not on fire - glowing. I'm choosing to find that encouraging.")
		return
	if leg == "oriel":
		planet.scale = Vector3.ONE * 2.0
		_say("Pip", "End of the Cradle's heading. One planet, with a ring round it. Half a ring. The other half's on the ground.")
		return
	if leg == "kaldra":
		planet.scale = Vector3.ONE * 2.0
		_say("Pip", "Off the edge of every chart. One planet. Half of it's daytime and half of it's night, and it's been that way forever.")
		return
	if leg == "meridian":
		planet.scale = Vector3.ONE * 1.8
		_say("Pip", "End of the Lantern's heading. A world made of... clouds? With islands on top. Floating ones. Nobody told me about floating ones.")
		return
	if leg == "seren":
		planet.scale = Vector3.ONE * 2.2
		_say("Pip", "Next stop: home. Verdance. It's been a while. I hope somebody watered the plants.")
		return
	# A space station orbiting Port Halcyon
	var station := Node3D.new()
	add_child(station)
	station.global_position = ship.global_position + Vector3(-50, 25, -380)
	Build.torus(station, 26.0, 30.0, Build.mat(Color(0.85, 0.87, 0.9), 0.3, 0.6), Vector3.ZERO, Vector3(70, 0, 0))
	Build.cyl(station, 3.0, 60.0, Build.mat(Color(0.5, 0.52, 0.55), 0.3, 0.8), Vector3.ZERO, Vector3(-20, 0, 0))
	for k in 6:
		Build.sphere(station, 1.0, Build.glow([Color(1, 0.6, 0.2), Color(0.4, 0.9, 1.0)][k % 2], 4.0), Vector3(cos(k * TAU / 6) * 28.0, 0, sin(k * TAU / 6) * 28.0).rotated(Vector3.RIGHT, deg_to_rad(70)))
	station.name = "Station"
	_say("Pip", "Port Halcyon. Busiest trade hub this side of the Veil - and home of Ilsa's Archive.")

func _arrive(delta: float) -> void:
	dist += _speed * delta
	_speed = lerp(_speed, 18.0, delta * 0.5)
	ship.position = Vector3(ship.position.x, ship.position.y, -dist)
	var st: Node3D = get_node_or_null("Station")
	if st:
		st.rotate_object_local(Vector3.FORWARD, delta * 0.05)
	if leg == "halcyon":
		if _t > 4.5 and _t - delta <= 4.5:
			_say("Ilsa", "Look at it, Jax. Nobody's charted the far side of Tessaly in three hundred years.")
		if _t > 7.5 and _t - delta <= 7.5:
			_say("Jax", "Then we'll be the first. Hold on - this landing might get bumpy.")
		if _t > 11.0:
			state = "end"
			_land_at("tessaly")
		return
	if leg == "tessaly":
		if _t > 4.0 and _t - delta <= 4.0:
			_say("Ilsa", "Jax, there are city lights down there. Somebody lives on the far side of the Veil.")
		if _t > 7.5 and _t - delta <= 7.5:
			_say("Jax", "And Krell transponders next to them. Vance beat us here. Take us down, Pip.")
		if _t > 11.0:
			state = "end"
			_land_at("solenne")
		return
	if leg == "solenne":
		if _t > 4.0 and _t - delta <= 4.0:
			_say("Ilsa", "Vance's ion trail runs straight into that planet. Embrys, the map calls it. 'The Forge.'")
		if _t > 7.5 and _t - delta <= 7.5:
			_say("Jax", "There's a settlement on the north shelf. Take us down next to it, Pip. Gently. It's on fire.")
		if _t > 11.0:
			state = "end"
			_land_at("embrys")
		return
	if leg == "embrys":
		if _t > 4.0 and _t - delta <= 4.0:
			_say("Korr", "(over comms) Krell fleet in orbit. Twelve ships, all docked on the north shore. Vance brought everyone.")
		if _t > 7.5 and _t - delta <= 7.5:
			_say("Ilsa", "There - the island village on the south shore. The beacons are Veil-builder work. Take us down beside them, Pip.")
		if _t > 11.0:
			state = "end"
			_land_at("oriel")
		return
	if leg == "oriel":
		if _t > 4.0 and _t - delta <= 4.0:
			_say("Korr", "(over comms) Prisoner's secure. And Vega - Krell Board flagship in orbit. The Ledger. That's Chairwoman Crane's ship.")
		if _t > 7.5 and _t - delta <= 7.5:
			_say("Ilsa", "Flak over the high plateau. There's a town down in the Lowlands, inside the fallen ring. Land us there, Pip.")
		if _t > 11.0:
			state = "end"
			_land_at("kaldra")
		return
	if leg == "kaldra":
		if _t > 4.0 and _t - delta <= 4.0:
			_say("Korr", "(over comms) Contact on the long-range scope. Gold hull. It's the Ledger - Crane got here first.")
		if _t > 7.5 and _t - delta <= 7.5:
			_say("Ilsa", "Campfires on the twilight line. People live here, Jax. Set us down near them, Pip.")
		if _t > 11.0:
			state = "end"
			_land_at("meridian")
		return
	if leg == "meridian":
		if _t > 4.0 and _t - delta <= 4.0:
			_say("Korr", "(over comms) Gold hull in orbit. The Ledger. She's here, Vega - and she's landing something heavy.")
		if _t > 7.5 and _t - delta <= 7.5:
			_say("Ilsa", "Islands, Jax. Floating gardens. There's a landing stone on the western one. Set us down there, Pip.")
		if _t > 11.0:
			state = "end"
			_land_at("seren")
		return
	if leg == "seren":
		if _t > 4.0 and _t - delta <= 4.0:
			_say("Korr", "(over comms) Prisoners secure. Both of them. Crane asked for a window seat. She didn't get one.")
		if _t > 7.5 and _t - delta <= 7.5:
			_say("Jax", "Pip. Plot a course for Verdance. Haven Falls. Set us down in the meadow above town.")
		if _t > 11.0:
			state = "end"
			_land_at("haven")
		return
	if _t > 4.0 and _t - delta <= 4.0:
		_say("Ilsa", "Take us down to the landing mesa, pilot. The Archive's on the west spire.")
	if _t > 9.0:
		state = "end"
		_land_at("halcyon")

func _update_dust(delta: float) -> void:
	var mm := dust.multimesh
	var origin := ship.position
	for i in dust_pos.size():
		var p := dust_pos[i]
		p.z += _speed * delta * 0.15
		if p.z > 20.0:
			p.z -= 170.0
		dust_pos[i] = p
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(p.x, p.y, origin.z + p.z)))

func _update_camera(delta: float) -> void:
	var target := ship.position + Vector3(0, 3.6, 10.5)
	if state == "arrive" or state == "end":
		target = ship.position + Vector3(-6, 3.5, 12.0)
	cam.position = cam.position.lerp(target, clamp(delta * 6.0, 0.0, 1.0)) if _t > 0.1 or state != "intro" else target
	var look := ship.position + Vector3(0, 3.0, -40)
	if state == "arrive" or state == "end":
		look = planet.global_position.lerp(ship.position, 0.6)
	cam.look_at(look)
	if _shake > 0.0:
		_shake = max(0.0, _shake - delta * 2.0)
		cam.h_offset = randf_range(-1, 1) * _shake * 0.3
		cam.v_offset = randf_range(-1, 1) * _shake * 0.3

func _land_at(world: String) -> void:
	Game.location = world
	Game.has_position = false
	Game.flags.erase({"halcyon": "checkpoint_h", "tessaly": "checkpoint_t", "solenne": "checkpoint_s", "embrys": "checkpoint_e", "oriel": "checkpoint_o", "kaldra": "checkpoint_k", "meridian": "checkpoint_m", "seren": "checkpoint_g", "haven": "checkpoint_hv"}.get(world, ""))
	Game.save_game()
	var t := create_tween()
	t.tween_property(fade, "color:a", 1.0, 1.2)
	t.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/%s.tscn" % world))
