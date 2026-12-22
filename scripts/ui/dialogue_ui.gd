class_name DialogueUI
extends CanvasLayer
## Conversation box with typewriter text and optional choices.
## A conversation is an Array of entries:
##   ["Speaker", "Line"]                      - a spoken line
##   {"choices": [["Label", Callable], ...]}  - player choice; the Callable runs when picked
##   Callable                                 - runs immediately when reached

signal finished

var panel: PanelContainer
var speaker_label: Label
var text_label: RichTextLabel
var choice_box: VBoxContainer
var hint: Label
var active := false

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
	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.07, 0.1, 0.9)
	sb.border_color = Color(1.0, 0.6, 0.2, 0.8)
	sb.border_width_top = 3
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.custom_minimum_size = Vector2(980, 190)
	panel.position = Vector2(-490, -240)
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	speaker_label = Label.new()
	speaker_label.add_theme_font_size_override("font_size", 24)
	vb.add_child(speaker_label)
	text_label = RichTextLabel.new()
	text_label.bbcode_enabled = true
	text_label.fit_content = true
	text_label.scroll_active = false
	text_label.add_theme_font_size_override("normal_font_size", 22)
	text_label.custom_minimum_size = Vector2(900, 60)
	vb.add_child(text_label)
	choice_box = VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 6)
	vb.add_child(choice_box)
	hint = Label.new()
	hint.text = "E / Space / Click  to continue"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.6, 0.7, 0.75))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(hint)
	visible = false

func start(lines: Array, on_done := Callable()) -> void:
	_lines = lines
	_index = 0
	_on_done = on_done
	active = true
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
	var speaker: String = entry[0]
	speaker_label.text = speaker.to_upper()
	speaker_label.add_theme_color_override("font_color", SPEAKER_COLORS.get(speaker, Color(0.9, 0.9, 0.9)))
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

## Whoever is speaking moves their mouth and hands.
func _set_talking(speaker: String) -> void:
	for n in get_tree().get_nodes_in_group("npc"):
		if n.model:
			n.model.talking = speaker != "" and (n.display_name == speaker or n.display_name.begins_with(speaker + " ") or n.display_name.ends_with(" " + speaker) or speaker.begins_with(n.display_name + " "))
	var p := get_tree().get_first_node_in_group("player")
	if p and p.model:
		p.model.talking = speaker == "Jax"

func _end() -> void:
	_set_talking("")
	active = false
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	finished.emit()
	if _on_done.is_valid():
		_on_done.call()
