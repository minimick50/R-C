class_name DialogueUI
extends CanvasLayer
## Conversation box with typewriter text and optional choices.
## A conversation is an Array of entries:
##   ["Speaker", "Line"]                      - a spoken line
##   {"choices": [["Label", Callable], ...]}  - player choice; the Callable runs when picked
##   Callable                                 - runs immediately when reached

signal finished

var panel: PanelContainer
static var open := false        # somebody is talking to Jax: robots leave him be until it is over
var speaker_label: Label
var _cam_talk: TalkCam
var text_label: RichTextLabel
var choice_box: VBoxContainer
var hint: Label
var active := false
var _frame: PanelContainer
var _view: SubViewport
var _cam: Camera3D
var _radio: TextureRect
var _faces := {}

var _lines: Array = []
var _index := 0
var _on_done: Callable
var _typing := false
var _choosing := false
var _tween: Tween

const SPEAKER_COLORS := {
	"Jax": Color(1.0, 0.62, 0.25), "Pip": Color(0.4, 0.95, 1.0), "Dez": Color(0.95, 0.75, 1.0),
	"Oona": Color(0.6, 1.0, 0.6), "Kito": Color(0.85, 1.0, 0.5), "Ilsa": Color(1.0, 0.85, 0.5), "Bo": Color(1.0, 0.9, 0.5),
}

func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	UI.setup()
	panel = PanelContainer.new()
	var sb := UI.box(Color(UI.NAVY, 0.94), 18, Vector2(24, 20))
	sb.border_color = UI.ORANGE
	sb.border_width_top = 5
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.custom_minimum_size = Vector2(1080, 210)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.position = Vector2(-540, -250)
	add_child(panel)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 24)
	panel.add_child(hb)
	# A live picture of whoever is talking
	_frame = PanelContainer.new()
	_frame.add_theme_stylebox_override("panel", UI.box(Color(0.16, 0.25, 0.36), 14, Vector2(5, 5), UI.ORANGE, 3))
	_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hb.add_child(_frame)
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.custom_minimum_size = Vector2(160, 160)
	_frame.add_child(holder)
	_view = SubViewport.new()
	_view.size = Vector2i(160, 160)
	_view.scaling_3d_scale = 2.0        # drawn at twice the size, for soft edges
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	holder.add_child(_view)
	_cam = Camera3D.new()
	_cam.fov = 28.0
	_cam.near = 0.1
	_cam.far = 8.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.25, 0.36)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.93, 1.0)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0             # so that wool and white coats keep their folds
	_view.own_world_3d = true
	_cam.environment = env
	_view.add_child(_cam)
	for l in [[Vector3(-35, 35, 0), Color(1.0, 0.95, 0.86), 1.5], [Vector3(-10, -140, 0), Color(0.55, 0.8, 1.0), 1.2]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		_view.add_child(d)
	_radio = UI.image("broadcast", Vector2(160, 160), UI.ORANGE)
	_frame.add_child(_radio)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	hb.add_child(vb)
	speaker_label = UI.label("", 28, UI.ORANGE, UI.title_font)
	vb.add_child(speaker_label)
	text_label = RichTextLabel.new()
	text_label.bbcode_enabled = true
	text_label.fit_content = true
	text_label.scroll_active = false
	text_label.add_theme_font_size_override("normal_font_size", 23)
	text_label.add_theme_color_override("default_color", UI.CREAM)
	text_label.custom_minimum_size = Vector2(800, 66)
	vb.add_child(text_label)
	choice_box = VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 6)
	vb.add_child(choice_box)
	hint = UI.label("E / Space / Click  to continue", 15, UI.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(hint)
	visible = false

func _exit_tree() -> void:
	open = false
	NPC.speaker = null

func start(lines: Array, on_done := Callable()) -> void:
	_lines = lines
	_index = 0
	_on_done = on_done
	active = true
	open = true
	visible = true
	_show_current()

func _show_current() -> void:
	for c in choice_box.get_children():
		c.queue_free()
	_choosing = false
	while _index < _lines.size() and _lines[_index] is Callable:
		_lines[_index].call()
		_index += 1
		if not active:
			return
	if _index >= _lines.size():
		_end()
		return
	var entry = _lines[_index]
	if entry is Dictionary:
		_choosing = true
		hint.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var first: Button = null
		for i in entry["choices"].size():
			var ch: Array = entry["choices"][i]
			var b := Button.new()
			b.text = "  %d.  %s" % [i + 1, ch[0]]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_font_size_override("font_size", 20)
			b.pressed.connect(_pick.bind(ch[1]))
			choice_box.add_child(b)
			if first == null:
				first = b
		if first:
			first.grab_focus()
		return
	hint.visible = true
	hint.text = "%s  to continue" % UI.key("interact")
	var speaker: String = entry[0]
	speaker_label.text = speaker.to_upper()
	speaker_label.add_theme_color_override("font_color", SPEAKER_COLORS.get(speaker, UI.GOLD))
	text_label.text = entry[1]
	text_label.visible_ratio = 0.0
	_typing = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	var t := _tween
	t.tween_property(text_label, "visible_ratio", 1.0, max(0.25, entry[1].length() * 0.018))
	t.tween_callback(func(): _typing = false)
	_set_talking(speaker)
	Sfx.play("pip_chirp" if speaker == "Pip" else "talk", -10.0)

func _pick(cb) -> void:
	Sfx.play("ui", -4.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if cb is Callable and cb.is_valid():
		cb.call()
	_index += 1
	if active:
		_show_current()

func replace_remaining(lines: Array) -> void:
	## Used by choices to branch the conversation.
	_lines = _lines.slice(0, _index + 1) + lines

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if _choosing:
		if event is InputEventKey and event.pressed and not event.echo:
			var n: int = event.keycode - KEY_1
			if n >= 0 and n < choice_box.get_child_count():
				choice_box.get_child(n).emit_signal("pressed")
				get_viewport().set_input_as_handled()
		return
	var advance: bool = event.is_action_pressed("interact") or event.is_action_pressed("jump") or event.is_action_pressed("fire") or (event is InputEventKey and event.pressed and event.keycode == KEY_ENTER)
	if advance:
		get_viewport().set_input_as_handled()
		if _typing:
			text_label.visible_ratio = 1.0
			_typing = false
		else:
			_index += 1
			_show_current()

## The picture is a small studio of its own, with a copy of the speaker in it, so it costs next to nothing to draw.
func _show_face(who: String, model: Humanoid) -> void:
	for k in _faces:
		_faces[k].visible = false
	var thing := Post.portrait(who) if model == null else ""
	var old: Array = OldRobot.faces.get(who, [])
	var live := model != null or who == "Pip" or thing != "" or not old.is_empty()
	_view.get_parent().visible = live
	_radio.visible = not live
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if live and visible else SubViewport.UPDATE_DISABLED
	# With edges smoothed as in the game itself: any other way, and the graphics driver has to prepare every material a second time, just as they begin to talk
	_view.msaa_3d = get_viewport().msaa_3d
	if not live:
		return
	if not _faces.has(who):
		if who == "Pip":
			var pip := Pip.new()
			_view.add_child(pip)
			pip.remove_from_group("pip")
			pip.set_process(false)
			pip.set_physics_process(false)
			_faces[who] = pip
		elif thing != "":
			_faces[who] = Models.place(_view, thing)
		elif not old.is_empty():
			_faces[who] = Models.place(_view, old[0], Vector3.ZERO, 0.0, 1.0, old[1])
		else:
			var h := Humanoid.new()
			_view.add_child(h)
			h.build(model.look)
			_faces[who] = h
	var f: Node3D = _faces[who]
	f.visible = true
	f.position = Vector3.ZERO
	f.rotation = Vector3(0, 0.32, 0)
	if f is Humanoid:
		(f as Humanoid).talking = true
		var h := f as Humanoid
		var k := h.scale.y
		# Beaks, feelers and top hats all have to fit in
		var back := 1.95 + maxf(0.0, h.tall - h.face.y - 0.35) * 1.1
		_cam.look_at_from_position(Vector3(0, h.face.y + 0.07, back) * k, Vector3(0, h.face.y + 0.02, 0) * k)
	elif thing != "":
		var y := 2.2 if thing.ends_with("clerk") else 0.0
		_cam.look_at_from_position(Vector3(0, y + 0.05, 2.4), Vector3(0, y, 0))
	elif not old.is_empty():
		_cam.look_at_from_position(Vector3(0, float(old[2]) + 0.1, old[3]), Vector3(0, old[2], 0))
	else:
		_cam.look_at_from_position(Vector3(0, 0.0, 1.3), Vector3(0, 0.0, 0))

## Whoever is speaking moves their mouth and hands, and appears in the picture.
func _set_talking(speaker: String) -> void:
	var face: Humanoid = null
	for n in get_tree().get_nodes_in_group("npc"):
		if n.model:
			n.model.talking = n.visible and speaker != "" and _is(n, speaker)
			if n.model.talking:
				face = n.model
	var p := get_tree().get_first_node_in_group("player")
	if p and p.model:
		p.model.talking = speaker == "Jax"
		if speaker == "Jax":
			face = p.model
	get_tree().call_group("pip", "chat", 3.0 if speaker == "Pip" else 0.0)
	# Everyone looks at whoever has the word, and Jax at the last one to have had it
	NPC.speaker = face if speaker != "Pip" else get_tree().get_first_node_in_group("pip") as Node3D
	if face == null and is_instance_valid(OldRobot.here.get(speaker)):
		NPC.speaker = OldRobot.here[speaker]
	if p and p.model:
		if speaker == "":
			p.model.watching = null
		elif speaker != "Jax" and NPC.speaker:
			p.model.watching = NPC.speaker
	if speaker == "":
		if is_instance_valid(_cam_talk):
			_cam_talk.leave()
	elif p is Player:
		if not is_instance_valid(_cam_talk):
			var with := _partner()
			if with:
				_cam_talk = TalkCam.begin(p, with)
		if is_instance_valid(_cam_talk):
			_cam_talk.turn(NPC.speaker)
	_show_face(speaker, face)

## The first of those with something still to say who is standing here with Jax.
func _partner() -> Humanoid:
	var p := get_tree().get_first_node_in_group("player") as Player
	for i in range(_index, _lines.size()):
		if not (_lines[i] is Array):
			continue
		for n in get_tree().get_nodes_in_group("npc"):
			if n.model and n.is_visible_in_tree() and _is(n, _lines[i][0]) and n.global_position.distance_to(p.global_position) < TalkCam.REACH:
				return n.model
	return null

func _is(n: NPC, speaker: String) -> bool:
	return (n.display_name == speaker or n.display_name.begins_with(speaker + " ") or n.display_name.ends_with(" " + speaker)
		or speaker.begins_with(n.display_name + " "))

func _end() -> void:
	_set_talking("")
	active = false
	open = false
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	finished.emit()
	if _on_done.is_valid():
		_on_done.call()
