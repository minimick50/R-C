extends Node3D
## Title screen: a slow camera orbit around the Kestrel on a jungle hill, with the main menu.

var cam: Camera3D
var ship: Node3D
var ui: CanvasLayer
var panel: VBoxContainer
var _t := 0.0

func _ready() -> void:
	Game.in_menu = true
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_scene()
	_build_ui()
	Sfx.start_ambience("jungle")

func _build_scene() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.12, 0.28, 0.55)
	sm.sky_horizon_color = Color(0.95, 0.65, 0.45)
	sm.ground_bottom_color = Color(0.1, 0.15, 0.1)
	sm.ground_horizon_color = Color(0.85, 0.6, 0.45)
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.fog_enabled = true
	env.fog_light_color = Color(0.85, 0.65, 0.55)
	env.fog_density = 0.008
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.75, 0.55)
	sun.light_energy = 1.3
	sun.rotation_degrees = Vector3(-18, 60, 0)
	sun.shadow_enabled = true
	add_child(sun)
	# Hill
	var ground := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 60.0
	gm.height = 30.0
	ground.mesh = gm
	ground.material_override = Build.mat(Color(0.2, 0.42, 0.15), 0.95)
	ground.position.y = -15.0
	add_child(ground)
	ship = Structures.ship(self, Vector3(0, -0.6, 0), 200.0)
	# Trees around
	var mat := Foliage.make_material(0.0, 0.12)
	var mat_glow := Foliage.make_material(1.6, 0.15)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var trees := []
	var palms := []
	var ferns := []
	var flowers := []
	for i in 120:
		var a := rng.randf() * TAU
		var r := rng.randf_range(14, 55)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		p.y = sqrt(max(0.0, 3600.0 - p.x * p.x - p.z * p.z)) * 0.25 - 15.0 - 0.3
		var tr := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), p)
		if i % 4 == 0:
			trees.append(tr)
		elif i % 4 == 1:
			palms.append(tr)
		elif i % 4 == 2:
			ferns.append(tr)
		else:
			flowers.append(tr)
	Foliage.scatter(self, Foliage.canopy_tree(), trees, mat)
	Foliage.scatter(self, Foliage.palm_tree(), palms, mat)
	Foliage.scatter(self, Foliage.fern(), ferns, mat)
	Foliage.scatter(self, Foliage.glow_flower(Color(1.0, 0.45, 0.75)), flowers, mat_glow)
	var planet := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 120.0
	pm.height = 240.0
	planet.mesh = pm
	var pmat := ShaderMaterial.new()
	pmat.shader = preload("res://shaders/planet.gdshader")
	pmat.set_shader_parameter("light_dir", Vector3(-0.8, 0.2, 0.5))
	planet.material_override = pmat
	planet.position = Vector3(-300, 160, -420)
	add_child(planet)
	cam = Camera3D.new()
	cam.far = 900.0
	add_child(cam)

func _process(delta: float) -> void:
	_t += delta
	var a := _t * 0.06 + 0.6
	cam.position = Vector3(sin(a) * 20.0, 5.5 + sin(_t * 0.2) * 0.8, cos(a) * 20.0)
	cam.look_at(Vector3(0, 3.5, 0))

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var shade := TextureRect.new()
	var g := GradientTexture2D.new()
	g.fill_from = Vector2(0, 0)
	g.fill_to = Vector2(1, 0)
	var grad := Gradient.new()
	grad.set_color(0, Color(0.0, 0.03, 0.06, 0.85))
	grad.set_color(1, Color(0.0, 0.03, 0.06, 0.0))
	g.gradient = grad
	shade.texture = g
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.anchor_bottom = 1.0
	shade.anchor_right = 0.6
	ui.add_child(shade)
	UI.setup()
	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", UI.box(UI.ORANGE, 8, Vector2(16, 5)))
	tag.position = Vector2(94, 84)
	tag.add_child(UI.label("VEGA COURIER CO.   \u2022   ANYWHERE, EVENTUALLY", 18, UI.NAVY, UI.bold_font))
	ui.add_child(tag)
	var title := UI.label("COSMIC\nCOURIER", 118, UI.CREAM, UI.title_font)
	title.add_theme_color_override("font_outline_color", UI.NAVY)
	title.add_theme_constant_override("outline_size", 24)
	title.add_theme_constant_override("line_spacing", -34)
	title.position = Vector2(90, 118)
	ui.add_child(title)
	title.pivot_offset = Vector2(0, 120)
	title.rotation_degrees = -2.0
	title.scale = Vector2.ONE * 0.9
	title.create_tween().tween_property(title, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	panel = VBoxContainer.new()
	panel.position = Vector2(96, 400)
	panel.custom_minimum_size = Vector2(380, 0)
	panel.add_theme_constant_override("separation", 12)
	ui.add_child(panel)
	_main_buttons()
	var foot := UI.label("Twelve episodes across the long lanes", 16, UI.MUTED)
	foot.anchor_top = 1.0
	foot.anchor_bottom = 1.0
	foot.position = Vector2(98, -46)
	ui.add_child(foot)

func _clear() -> void:
	for c in panel.get_children():
		c.queue_free()

func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(380, 58)
	b.add_theme_font_size_override("font_size", 25)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(func():
		Sfx.play("ui", -4.0)
		cb.call())
	panel.add_child(b)
	return b

func _main_buttons() -> void:
	_clear()
	var first: Button = null
	if Game.has_save():
		first = _button("  Continue", _continue)
	var ng := _button("  New Game", _new_game_pressed)
	if first == null:
		first = ng
	_button("  Settings", _settings)
	_button("  Quit", func(): get_tree().quit())
	first.call_deferred("grab_focus")

func _new_game_pressed() -> void:
	if Game.has_save():
		_clear()
		var l := Label.new()
		l.text = "Start a new game?\nYour current save will be overwritten."
		l.add_theme_font_size_override("font_size", 22)
		panel.add_child(l)
		_button("  Yes, start fresh", _start_new)
		_button("  Back", _main_buttons)
	else:
		_start_new()

func _start_new() -> void:
	Game.new_game()
	Game.in_menu = false
	Game.save_game()
	get_tree().change_scene_to_file("res://scenes/jungle.tscn")

func _continue() -> void:
	if not Game.load_game():
		Game.notify.emit("Save could not be loaded.", Color(1, 0.4, 0.3))
		return
	Game.in_menu = false
	if Game.location == "space":
		get_tree().change_scene_to_file("res://scenes/flight.tscn")
	elif Game.location == "halcyon":
		get_tree().change_scene_to_file("res://scenes/halcyon.tscn")
	elif Game.location == "tessaly":
		get_tree().change_scene_to_file("res://scenes/tessaly.tscn")
	elif Game.location == "solenne":
		get_tree().change_scene_to_file("res://scenes/solenne.tscn")
	elif Game.location == "embrys":
		get_tree().change_scene_to_file("res://scenes/embrys.tscn")
	elif Game.location == "oriel":
		get_tree().change_scene_to_file("res://scenes/oriel.tscn")
	elif Game.location == "kaldra":
		get_tree().change_scene_to_file("res://scenes/kaldra.tscn")
	elif Game.location == "meridian":
		get_tree().change_scene_to_file("res://scenes/meridian.tscn")
	elif Game.location == "seren":
		get_tree().change_scene_to_file("res://scenes/seren.tscn")
	elif Game.location == "haven":
		get_tree().change_scene_to_file("res://scenes/haven.tscn")
	elif Game.location == "vesper":
		get_tree().change_scene_to_file("res://scenes/vesper.tscn")
	elif Game.location == "jubilee":
		get_tree().change_scene_to_file("res://scenes/jubilee.tscn")
	elif Game.location == "farthing":
		get_tree().change_scene_to_file("res://scenes/farthing.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/jungle.tscn")

func _settings() -> void:
	_clear()
	GameMenus.build_settings_controls(panel)
	_button("  Back", func():
		Game.save_settings()
		_main_buttons())
