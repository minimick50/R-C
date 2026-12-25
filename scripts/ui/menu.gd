extends Node3D
## Title screen: Jax and Pip in front of the Tuppence on a jungle hill at sunset, with the main menu.

var cam: Camera3D
var ship: Node3D
var ui: CanvasLayer
var panel: VBoxContainer
var _t := 0.0
var jax: Humanoid
var pip: Pip
var _act_t := 5.0
var _act := 0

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
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.06
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.fog_enabled = true
	env.fog_light_color = Color(0.9, 0.62, 0.5)
	env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.75, 0.55)
	sun.light_energy = 2.0
	sun.rotation_degrees = Vector3(-24, 38, 0)
	sun.shadow_enabled = true
	add_child(sun)
	# A cool rim from behind, so that the two of them stand out from the trees
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.5, 0.75, 1.0)
	rim.light_energy = 0.7
	rim.rotation_degrees = Vector3(-28, -140, 0)
	add_child(rim)
	# Hill
	var ground := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 60.0
	gm.height = 30.0
	ground.mesh = gm
	ground.material_override = Build.mat(Color(0.32, 0.5, 0.2), 0.95, 0.0, 0.0, "grass")
	ground.position.y = -15.0
	add_child(ground)
	ship = Structures.ship(self, Vector3(3.6, -0.55, -7.5), -38.0)
	_build_heroes()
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
		var r := rng.randf_range(18, 55)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if i % 4 >= 2:
			p *= rng.randf_range(0.25, 1.0)
		# Keep the view open, with the trees as a frame behind
		if p.z > -4.0 and absf(p.x) < 14.0 + p.z or (p - Vector3(3.6, 0, -7.5)).length() < 10.0 and i % 4 < 2:
			continue
		if (p - Vector3(3.6, 0, -7.5)).length() < 6.0 or Vector2(p.x - 1.4, p.z - 5.0).length() < 1.6:
			continue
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
	var blades := []
	for i in 2600:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 24.0
		var p := Vector3(cos(a) * r, 0, sin(a) * r - 4.0)
		if Vector2(p.x - 1.0, p.z - 5.0).length() < 1.5 or p.z > 8.2:
			continue
		p.y = sqrt(maxf(0.0, 3600.0 - p.x * p.x - p.z * p.z)) * 0.25 - 15.0 - 0.04
		blades.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.55, 1.05)), p))
	Foliage.scatter(self, Foliage.grass_tuft(), blades, mat, [], false)
	var planet := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 120.0
	pm.height = 240.0
	planet.mesh = pm
	var pmat := ShaderMaterial.new()
	pmat.shader = preload("res://shaders/planet.gdshader")
	pmat.set_shader_parameter("light_dir", Vector3(0.8, 0.3, 0.6))
	planet.material_override = pmat
	planet.position = Vector3(-90, 210, -560)
	add_child(planet)
	cam = Camera3D.new()
	cam.far = 900.0
	add_child(cam)

## Jax stands at ease with his blaster out and the hammer on his back; Pip stands beside him.
func _build_heroes() -> void:
	var spot := Vector3(1.55, -0.02, 5.0)
	jax = Humanoid.new()
	add_child(jax)
	jax.build({"hero": true, "glow": true, "backpack": true, "gauntlet": true})
	jax.set_boot_glow(false)
	jax.position = spot
	jax.rotation_degrees.y = -12.0
	var gun := Gear.blaster()
	jax.hand_r.add_child(gun)
	gun.rotation_degrees = Vector3(90, 0, 0)
	gun.position = Vector3(0, -0.02, 0.02)
	var hammer := Gear.hammer()
	jax.torso.add_child(hammer)
	hammer.position = Vector3(0.3, 0.05, -0.38)
	hammer.rotation_degrees = Vector3(0, 0, 150)
	pip = Pip.new()
	add_child(pip)
	pip.set_physics_process(false)
	pip.perch = spot + Vector3(-1.05, 0.0, 0.25)
	pip.position = pip.perch
	pip.rotation_degrees.y = 14.0

func _process(delta: float) -> void:
	_t += delta
	cam.fov = 48.0
	cam.position = Vector3(-0.55 + sin(_t * 0.13) * 0.35, 1.75 + sin(_t * 0.19) * 0.10, 9.6 + cos(_t * 0.11) * 0.25)
	cam.look_at(Vector3(-0.15 + sin(_t * 0.13) * 0.12, 1.75, 0))
	# Every so often they do something
	_act_t -= delta
	if _act_t <= 0.0:
		_act_t = randf_range(6.0, 9.0)
		_act = (_act + 1) % 3
		match _act:
			0: jax.cheer()
			1: pip.feel(Pip.Mood.HAPPY, 3.0)
			2:
				pip.chat(2.5)
				pip.feel(Pip.Mood.LOVE, 2.5)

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
	var title := Control.new()
	title.position = Vector2(90, 118)
	ui.add_child(title)
	for l in [["JAX AND PIP", 116, UI.CREAM, Vector2(0, -8)], ["ADVENTURES", 84, UI.ORANGE, Vector2(4, 108)]]:
		var word := UI.label(l[0], l[1], l[2], UI.title_font)
		word.add_theme_color_override("font_outline_color", UI.NAVY)
		word.add_theme_constant_override("outline_size", 24)
		word.position = l[3]
		title.add_child(word)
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
	var foot := UI.label("Thirteen episodes across the long lanes", 16, UI.MUTED)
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

## The second file is not there, or is of another version. Nothing can be started without it, so this is all there is to do.
func _part_missing(news := "") -> void:
	_clear()
	panel.visible = true
	var l := UI.label("The second part of the game is from another version. Get it again. If that does not help, download both files again."
		if Parts.wrong else "One file of the game is missing: %s. It goes in the same folder as the program." % Parts.FILE, 21)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(520, 0)
	panel.add_child(l)
	if news != "":
		var n := UI.label(news, 19, UI.ORANGE)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.custom_minimum_size = Vector2(520, 0)
		panel.add_child(n)
	_button("  Get it now", _fetch_part).call_deferred("grab_focus")
	_button("  Look for it again", func():
		Parts.look()
		if Parts.whole:
			get_tree().reload_current_scene()
		else:
			_part_missing("It is still not there."))
	_button("  Quit", func(): get_tree().quit())

func _fetch_part() -> void:
	_clear()
	var l := UI.label("Fetching the second part...", 24)
	panel.add_child(l)
	var get_ := HTTPRequest.new()
	get_.use_threads = true
	get_.download_file = "user://part2.zip"
	add_child(get_)
	_button("  Stop", func():
		get_.cancel_request()
		get_.queue_free()
		_part_missing()).call_deferred("grab_focus")
	var tick := Timer.new()
	tick.wait_time = 0.25
	tick.autostart = true
	tick.timeout.connect(func():
		if get_.get_body_size() > 0:
			l.text = "Fetching the second part: %d of %d MB" % [get_.get_downloaded_bytes() / 1000000, get_.get_body_size() / 1000000])
	get_.add_child(tick)
	get_.request_completed.connect(func(result: int, code: int, _head: PackedStringArray, _body: PackedByteArray):
		get_.queue_free()
		var zip := ZIPReader.new()
		var ok := false
		if result == HTTPRequest.RESULT_SUCCESS and code == 200 and zip.open("user://part2.zip") == OK:
			ok = zip.file_exists(Parts.FILE) and Parts.keep(zip.read_file(Parts.FILE))
			zip.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://part2.zip"))
		if ok:
			get_tree().reload_current_scene()
		else:
			_part_missing("" if Parts.wrong else "That did not work. Is there a connection to the internet? It can also be downloaded by hand, from the same page as the game."))
	if get_.request(Parts.LINK) != OK:
		get_.queue_free()
		_part_missing("That did not work. It can also be downloaded by hand, from the same page as the game.")

func _main_buttons() -> void:
	if not Parts.whole:
		_part_missing()
		return
	_clear()
	panel.visible = true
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
	var id := {"space": "flight", "verdance": "jungle"}.get(Game.location, Game.location) as String
	var path := "res://scenes/%s.tscn" % id
	get_tree().change_scene_to_file(path if ResourceLoader.exists(path) else "res://scenes/jungle.tscn")

func _settings() -> void:
	# A sheet of its own over the logo: the list is too long to stand under it
	var sheet := PanelContainer.new()
	var sb := UI.box(Color(UI.NAVY, 0.94), 20, Vector2(38, 26))
	sb.border_color = UI.ORANGE
	sb.border_width_top = 7
	sheet.add_theme_stylebox_override("panel", sb)
	sheet.position = Vector2(60, 90)
	panel.get_parent().add_child(sheet)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	sheet.add_child(vb)
	vb.add_child(UI.label("SETTINGS", 38, UI.ORANGE, UI.title_font))
	GameMenus.build_settings_controls(vb)
	var back := _button("  Back", func():
		Game.save_settings()
		sheet.queue_free()
		_main_buttons())
	back.reparent(vb)
	back.call_deferred("grab_focus")
	panel.visible = false
