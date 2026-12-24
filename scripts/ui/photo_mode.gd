class_name PhotoMode
extends CanvasLayer
## Photo mode: the world stands still while a free camera flies about it. Jax can be posed and turned, the lens zoomed and
## focused, and a look laid over the picture. Pictures are saved in the player's own Pictures folder.

signal finished

const LOOKS := ["Plain", "Warm film", "Night blue", "Noir", "Comic", "Daydream", "Old postcard"]
const POSES := ["As he was", "At ease", "Hooray!", "Hammer up", "Slam!", "Power slide", "Take aim", "Full tilt", "Telling a story"]
const RANGE := 45.0            # how far from the start the camera may go
const FOLDER := "Jax and Pip Adventures"

var player: Player
var _cam: Camera3D
var _was: Camera3D
var _home := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _roll := 0.0
var _fov := 60.0
var _blur := false
var _look := 0
var _pose := 0
var _cast := 0                 # 0 both, 1 without Pip, 2 nobody
var _bars := false
var _hidden: Array = []
var _look_rect: ColorRect
var _look_mat: ShaderMaterial
var _finder: SubViewport
var _finder_cam: Camera3D
var _guide: Control
var _status: Label
var _bar_top: ColorRect
var _bar_low: ColorRect
var _flash: ColorRect
var _busy := false
var _turn := 0.0
var _speed_was := 0.0
var _mode_was := Node.PROCESS_MODE_INHERIT

static func start(host: Node, p: Player) -> PhotoMode:
	var m := PhotoMode.new()
	m.player = p
	host.add_child(m)
	return m

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_was = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.far = _was.far if _was else 2000.0
	_cam.near = 0.05
	add_child(_cam)
	if _was:
		_cam.global_transform = _was.global_transform
		_fov = _was.fov
		_cam.environment = _was.environment
	var e := _cam.global_basis.get_euler()
	_yaw = e.y
	_pitch = e.x
	_home = _cam.global_position
	_cam.cull_mask &= ~(1 << 19)
	_cam.make_current()
	_build_range_finder()
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var c := n as CanvasLayer
		if c != self and c.visible:
			_hidden.append(c)
			c.visible = false
	if player:
		_mode_was = player.model.process_mode
		_speed_was = player.model.speed
	_build()

func _build() -> void:
	UI.setup()
	_look_mat = ShaderMaterial.new()
	_look_mat.shader = preload("res://shaders/photo.gdshader")
	_look_rect = _fill(Color.WHITE)
	_look_rect.material = _look_mat
	_bar_top = _fill(Color.BLACK)
	_bar_top.anchor_bottom = 0.11
	_bar_low = _fill(Color.BLACK)
	_bar_low.anchor_top = 0.89
	_flash = _fill(Color(1, 1, 1, 0))
	_guide = Control.new()
	_guide.set_anchors_preset(Control.PRESET_FULL_RECT)
	_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_guide)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(Color(UI.NAVY, 0.82), 14, Vector2(20, 14)))
	card.position = Vector2(28, 28)
	_guide.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	card.add_child(col)
	col.add_child(UI.label("PHOTO MODE", 26, UI.ORANGE, UI.title_font))
	_status = UI.label("", 17, UI.CREAM)
	col.add_child(_status)
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", UI.box(Color(UI.NAVY, 0.82), 14, Vector2(22, 10)))
	strip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	strip.position.y -= 26
	_guide.add_child(strip)
	var help := "Move  WASD, Space, Q     Zoom  wheel     Pose  1     Turn Jax  Z X     Look  2     Blur  3     Who  4     Bars  5     Tilt  6     Hide this  H     Take it  LMB     Leave  Esc"
	if UI.using_pad:
		help = "Move  sticks, LT RT     Zoom  LB RB     Pose  X     Look  Y     Blur  LEFT     Who  RIGHT     Bars  UP     Tilt  DOWN     Take it  A     Leave  B"
	strip.add_child(UI.label(help, 16, UI.CREAM))
	_apply()

func _fill(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r

func _apply() -> void:
	_look_mat.set_shader_parameter("look", _look)
	_look_mat.set_shader_parameter("blur", _blur)
	_look_mat.set_shader_parameter("away", _finder.get_texture())
	_look_mat.set_shader_parameter("corner", 0.0 if _look == 0 else (0.55 if _look in [3, 6] else 0.35))
	_look_rect.visible = _look > 0 or _blur
	_bar_top.visible = _bars
	_bar_low.visible = _bars
	var lines := "Look: %s\nBlur: %s" % [LOOKS[_look], "on" if _blur else "off"]
	if player:
		lines = "Pose: %s\n%s\nIn the picture: %s" % [POSES[_pose], lines, ["Jax and Pip", "Jax", "nobody"][_cast]]
	_status.text = lines
	if player:
		player.model.visible = _cast < 2
		get_tree().set_group("pip", "visible", _cast == 0)

func _unhandled_input(event: InputEvent) -> void:
	if _busy:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouseMotion:
		var k := 0.0022 * Game.mouse_sensitivity * _fov / 65.0
		_yaw -= event.relative.x * k
		_pitch = clampf(_pitch - event.relative.y * k * (-1.0 if Game.invert_y else 1.0), -1.5, 1.5)
		return
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT: _snap()
			MOUSE_BUTTON_WHEEL_UP: _fov = maxf(12.0, _fov - 3.0)
			MOUSE_BUTTON_WHEEL_DOWN: _fov = minf(105.0, _fov + 3.0)
	elif event is InputEventKey:
		match event.physical_keycode:
			KEY_1: _next_pose()
			KEY_2: _set_look()
			KEY_3: _blur = not _blur
			KEY_4: _cast = (_cast + 1) % 3
			KEY_5: _bars = not _bars
			KEY_6: _roll = [0.0, 0.14, -0.14][([0.0, 0.14, -0.14].find(_roll) + 1) % 3]
			KEY_H: _guide.visible = not _guide.visible
			KEY_ENTER, KEY_KP_ENTER: _snap()
			KEY_ESCAPE, KEY_P: stop()
		_tick_ui(event.physical_keycode)
	elif event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_X: _next_pose()
			JOY_BUTTON_Y: _set_look()
			JOY_BUTTON_DPAD_LEFT: _blur = not _blur
			JOY_BUTTON_DPAD_RIGHT: _cast = (_cast + 1) % 3
			JOY_BUTTON_DPAD_UP: _bars = not _bars
			JOY_BUTTON_DPAD_DOWN: _roll = [0.0, 0.14, -0.14][([0.0, 0.14, -0.14].find(_roll) + 1) % 3]
			JOY_BUTTON_BACK: _guide.visible = not _guide.visible
			JOY_BUTTON_A: _snap()
			JOY_BUTTON_B, JOY_BUTTON_START: stop()
	if is_inside_tree() and not is_queued_for_deletion():
		_apply()

func _tick_ui(key: int) -> void:
	if key >= KEY_1 and key <= KEY_6:
		Sfx.play("ui", -10.0, 1.3)

func _set_look() -> void:
	_look = (_look + 1) % LOOKS.size()

func _next_pose() -> void:
	if player == null:
		return
	_pose = (_pose + 1) % POSES.size()
	var m := player.model
	m.process_mode = Node.PROCESS_MODE_ALWAYS if _pose > 0 else _mode_was
	m.speed = 0.0
	m.sliding = false
	m.slamming = false
	m.aiming = false
	m.talking = false
	m.grounded = true
	m._attack_t = -1.0
	if POSES[_pose] in ["Hammer up", "Slam!"]:
		player._draw_hammer()
	else:
		player._stow_hammer()

## Some poses have to be held: the figure would otherwise finish the move.
func _hold_pose() -> void:
	if player == null or _pose == 0:
		return
	var m := player.model
	match POSES[_pose]:
		"Hooray!":
			if m._rig._cheer_t < 0.0 or m._rig._cheer_t > 1.3:
				m._rig._cheer_t = 0.35
		"Hammer up":
			m._attack_kind = 2
			m._attack_t = HeroRig.SWING_TIME * 0.2
		"Slam!":
			m.slamming = true
			m.grounded = false
			m._air_t = 0.2
		"Power slide": m.sliding = true
		"Take aim":
			m.aiming = true
			m.aim_pitch = 0.08
		"Full tilt": m.speed = 9.5
		"Telling a story": m.talking = true

func _process(delta: float) -> void:
	if _busy:
		return
	delta = minf(delta, 0.05)
	_hold_pose()
	var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var rise := Input.get_action_strength("jump") - (1.0 if Input.is_physical_key_pressed(KEY_Q) else 0.0)
	if UI.using_pad:
		rise = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
		var r := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		if r.length() > 0.18:
			_yaw -= r.x * delta * 1.8
			_pitch = clampf(_pitch - r.y * delta * 1.5, -1.5, 1.5)
		_fov = clampf(_fov + (float(Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER)) - float(Input.is_joy_button_pressed(0,
			JOY_BUTTON_RIGHT_SHOULDER))) * delta * 40.0, 12.0, 105.0)
	if player:
		_turn = float(Input.is_physical_key_pressed(KEY_Z)) - float(Input.is_physical_key_pressed(KEY_X))
		player.model.rotation.y += _turn * delta * 2.2
	var b := Basis.from_euler(Vector3(_pitch, _yaw, 0))
	var v := (b * Vector3(move.x, 0, move.y) + Vector3.UP * rise) * (9.0 if Input.is_action_pressed("sprint") else 3.5)
	var at := _cam.global_position + v * delta
	at = _home + (at - _home).limit_length(RANGE)
	if player:
		at.y = maxf(at.y, Terrain.height_at(at.x, at.z) + 0.25)
	_cam.global_transform = Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, _roll)), at)
	_cam.fov = lerpf(_cam.fov, _fov, clampf(delta * 12.0, 0.0, 1.0))
	_focus()

## A second, hidden view of the same world that holds distances instead of colours. It only runs while the blur is on.
func _build_range_finder() -> void:
	_finder = SubViewport.new()
	_finder.use_hdr_2d = true
	_finder.world_3d = get_viewport().find_world_3d()
	_finder.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_finder.positional_shadow_atlas_size = 0
	add_child(_finder)
	_finder_cam = Camera3D.new()
	_finder_cam.near = _cam.near
	_finder_cam.far = _cam.far
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	_finder_cam.environment = plain
	_finder.add_child(_finder_cam)
	var sheet := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	sheet.mesh = q
	sheet.layers = 1 << 19
	sheet.extra_cull_margin = 16384.0
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/distance.gdshader")
	m.render_priority = 127
	sheet.material_override = m
	_finder_cam.add_child(sheet)
	sheet.position.z = -1.0

## The lens is focused on Jax while he is in the picture, otherwise on whatever is in the middle of it.
func _focus() -> void:
	_finder.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _blur else SubViewport.UPDATE_DISABLED
	if not _blur:
		return
	_finder.size = Vector2i(get_viewport().get_texture().get_size())
	_finder_cam.global_transform = _cam.global_transform
	_finder_cam.fov = _cam.fov
	var far := 12.0
	if player and _cast < 2:
		far = -_cam.to_local(player.model.global_position + Vector3.UP * 1.3).z
	else:
		var to := _cam.global_position - _cam.global_basis.z * 200.0
		var hit := _cam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_cam.global_position, to))
		if not hit.is_empty():
			far = -_cam.to_local(hit["position"]).z
	_look_mat.set_shader_parameter("focus", maxf(far, 0.3))

static func folder() -> String:
	var base := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	return (base if base != "" else "user://photos").path_join(FOLDER if base != "" else "")

func _snap() -> void:
	_busy = true
	var guide := _guide.visible
	_guide.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var dir := folder()
	var ok := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir)) == OK
	if not ok:
		dir = "user://photos"
		DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("jax_and_pip_%s.png" % Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_"))
	ok = img != null and img.save_png(path) == OK
	_guide.visible = guide
	_flash.color.a = 0.85
	create_tween().tween_property(_flash, "color:a", 0.0, 0.35)
	Sfx.play("ui", -2.0, 1.7)
	_apply()
	_status.text += "\n" + ("Saved in %s" % ProjectSettings.globalize_path(path).get_base_dir() if ok else "Could not save the picture.")
	if ok:
		Game.flags["photo"] = true
	_busy = false

func stop() -> void:
	if player:
		var m := player.model
		m.process_mode = _mode_was
		m.speed = _speed_was
		m.sliding = false
		m.slamming = false
		m.aiming = false
		m.talking = false
		m._attack_t = -1.0
		m.visible = true
		player._stow_hammer()
		get_tree().set_group("pip", "visible", true)
	for c in _hidden:
		if is_instance_valid(c):
			c.visible = true
	if is_instance_valid(_was):
		_was.make_current()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	finished.emit()
	queue_free()
