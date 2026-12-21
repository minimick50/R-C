extends CanvasLayer
## On-screen display: health, doubloons, lodestones, wind and sail, messages.

const INK := Color(0.06, 0.06, 0.07)
const WOOD := Color(0.12, 0.09, 0.07)
const BRASS := Color(0.84, 0.67, 0.36)
const PARCH := Color(0.96, 0.92, 0.82)
const BLOOD := Color(0.76, 0.15, 0.13)
const BODY_FONT = preload("res://fonts/AlegreyaSans-Bold.ttf")
const TITLE_FONT = preload("res://fonts/PirataOne-Regular.ttf")

var main: Node
var root: Control
var draw_layer: Control
var glass_label: Label
var prompt_label: Label
var banner: Label
var title_box: VBoxContainer
var controls_label: Label
var fade: ColorRect
var banner_time := 0.0
var glass_shown := 0.0
var objective_label: Label

var dialog_panel: PanelContainer
var dialog_name: Label
var dialog_text: Label
var dialog_choices: Label
var dialog_pages: Array = []
var dialog_page := 0
var dialog_options: Array = []
var dialog_choice := 0
var dialog_callback: Callable
var dialog_chars := 0.0
var dialog_open := false

var pause_panel: PanelContainer
var progress_label2: Label
var hint_label: Label
var progress_label: Label
var map_open := false
var boss_name := ""
var boss_frac := 0.0


func _ready() -> void:
	ThemeDB.fallback_font = BODY_FONT
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font = BODY_FONT
	th.set_color("font_color", "Button", PARCH)
	th.set_color("font_hover_color", "Button", Color(1.0, 0.9, 0.65))
	th.set_color("font_focus_color", "Button", Color(1.0, 0.9, 0.65))
	th.set_color("font_color", "CheckButton", PARCH)
	th.set_color("font_hover_color", "CheckButton", Color(1.0, 0.9, 0.65))
	th.set_color("font_focus_color", "CheckButton", Color(1.0, 0.9, 0.65))
	for st in ["normal", "hover", "focus", "pressed"]:
		th.set_stylebox(st, "Button", _button_style([Color(0.16, 0.12, 0.09, 0.9), Color(0.26, 0.19, 0.12, 0.95), Color(0.3, 0.22, 0.13, 0.95), Color(0.1, 0.07, 0.05, 0.95)][["normal", "hover", "focus", "pressed"].find(st)]))
	root.theme = th
	add_child(root)

	draw_layer = Control.new()
	draw_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	draw_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw_layer.draw.connect(_draw_hud)
	root.add_child(draw_layer)

	glass_label = _label(28, HORIZONTAL_ALIGNMENT_LEFT)
	glass_label.position = Vector2(62, 62)
	root.add_child(glass_label)

	prompt_label = _label(24, HORIZONTAL_ALIGNMENT_CENTER)
	prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.offset_left = -400
	prompt_label.offset_right = 400
	prompt_label.offset_top = -90
	prompt_label.offset_bottom = -50
	root.add_child(prompt_label)

	banner = _label(26, HORIZONTAL_ALIGNMENT_CENTER)
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.offset_left = -520
	banner.offset_right = 520
	banner.offset_top = 104
	banner.offset_bottom = 330
	banner.label_settings.font_color = PARCH
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.modulate.a = 0.0
	root.add_child(banner)

	controls_label = _label(17, HORIZONTAL_ALIGNMENT_LEFT)
	controls_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	controls_label.offset_left = 20
	controls_label.offset_top = -225
	controls_label.offset_right = 520
	controls_label.offset_bottom = -16
	controls_label.text = "WASD move   Mouse look   Space jump\nLeft click / J  sword (3-hit combo, hold to charge a spin)\nShift  roll   F  shield (hold)   C  lock on   E  talk / interact / board boat\nRight click / V  aim gun, then click to fire   1-4  switch guns\nQ  boomerang   G  bomb   Z  spyglass   X  grapple\nIn the boat: W/S raise / lower sail, A/D wheel, R anchor, Click swivel gun, B shot type, T conch, H patch hole\nM  sea chart\nEsc  pause menu      F1  show / hide this list"
	controls_label.visible = false
	root.add_child(controls_label)

	fade = ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(1, 1, 1, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)

	title_box = VBoxContainer.new()
	title_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title_box)
	var t := _label(120, HORIZONTAL_ALIGNMENT_CENTER)
	t.text = "Gale Isles"
	t.label_settings.font = TITLE_FONT
	t.label_settings.outline_size = 0
	t.label_settings.shadow_size = 14
	t.label_settings.shadow_offset = Vector2(4, 6)
	t.label_settings.shadow_color = Color(0, 0, 0, 0.55)
	t.label_settings.font_color = Color(0.98, 0.9, 0.7)
	title_box.add_child(t)
	var sub := _label(26, HORIZONTAL_ALIGNMENT_CENTER)
	sub.text = "Raise the sail. Mind the wind. Keep your powder dry."
	sub.label_settings.font_color = BRASS
	title_box.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 60)
	title_box.add_child(gap)
	var press := _label(24, HORIZONTAL_ALIGNMENT_CENTER)
	press.text = ""
	press.name = "Press"
	title_box.add_child(press)
	var menu := VBoxContainer.new()
	menu.name = "Menu"
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_theme_constant_override("separation", 10)
	title_box.add_child(menu)

	objective_label = _label(18, HORIZONTAL_ALIGNMENT_CENTER)
	objective_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	objective_label.offset_left = -400
	objective_label.offset_right = 400
	objective_label.offset_top = 14
	objective_label.offset_bottom = 40
	objective_label.label_settings.font_color = Color(1.0, 0.95, 0.7)
	root.add_child(objective_label)

	_build_dialog()
	_build_pause()


func build_title_menu(has_save: bool) -> void:
	var menu := title_box.get_node("Menu") as VBoxContainer
	var entries: Array = []
	if has_save:
		entries.append(["Continue Voyage  (%d%%)" % int(floor(main.completion() * 100.0)), func(): main.start_game()])
		entries.append(["New Game", _confirm_new_game])
	else:
		entries.append(["Set Sail", func(): main.start_game()])
	entries.append(["Quit", func(): get_tree().quit()])
	var first: Button = null
	for e in entries:
		var b := Button.new()
		b.text = e[0]
		b.custom_minimum_size = Vector2(300, 52)
		b.add_theme_font_size_override("font_size", 26)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(e[1])
		b.mouse_entered.connect(b.grab_focus)
		menu.add_child(b)
		if first == null:
			first = b
	first.grab_focus.call_deferred()


var new_game_armed := false


func _confirm_new_game() -> void:
	var b: Button = null
	for c in title_box.get_node("Menu").get_children():
		if c.text == "New Game" or c.text.begins_with("Erase"):
			b = c
	if new_game_armed:
		main.new_game()
		return
	new_game_armed = true
	b.text = "Erase your save? Click again"
	main.play_sfx("tick")
	get_tree().create_timer(3.0).timeout.connect(func():
		new_game_armed = false
		if is_instance_valid(b):
			b.text = "New Game")


func _button_style(bg: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = BRASS.darkened(0.15)
	sb.set_border_width_all(2)
	sb.border_width_left = 5
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _panel_style(bg: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = BRASS.darkened(0.1)
	sb.set_border_width_all(2)
	sb.border_width_top = 4
	sb.set_corner_radius_all(4)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 10
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 16
	sb.content_margin_bottom = 18
	return sb


func _build_dialog() -> void:
	dialog_panel = PanelContainer.new()
	dialog_panel.add_theme_stylebox_override("panel", _panel_style(Color(WOOD.r, WOOD.g, WOOD.b, 0.94)))
	dialog_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dialog_panel.offset_left = -440
	dialog_panel.offset_right = 440
	dialog_panel.offset_top = -150
	dialog_panel.offset_bottom = -30
	dialog_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dialog_panel.visible = false
	dialog_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dialog_panel)
	var vb := VBoxContainer.new()
	dialog_panel.add_child(vb)
	dialog_name = _label(32, HORIZONTAL_ALIGNMENT_LEFT)
	dialog_name.label_settings.font = TITLE_FONT
	dialog_name.label_settings.font_color = BRASS
	vb.add_child(dialog_name)
	dialog_text = _label(23, HORIZONTAL_ALIGNMENT_LEFT)
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_text.custom_minimum_size = Vector2(820, 0)
	dialog_text.label_settings.outline_size = 0
	dialog_text.label_settings.shadow_size = 0
	dialog_text.label_settings.font_color = PARCH
	vb.add_child(dialog_text)
	dialog_choices = _label(22, HORIZONTAL_ALIGNMENT_LEFT)
	dialog_choices.label_settings.outline_size = 0
	dialog_choices.label_settings.shadow_size = 0
	dialog_choices.label_settings.font_color = Color(0.95, 0.78, 0.45)
	vb.add_child(dialog_choices)


func _build_pause() -> void:
	pause_panel = PanelContainer.new()
	pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_panel.add_theme_stylebox_override("panel", _panel_style(Color(WOOD.r, WOOD.g, WOOD.b, 0.96)))
	pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	pause_panel.offset_left = -520
	pause_panel.offset_right = 520
	pause_panel.offset_top = -330
	pause_panel.offset_bottom = 330
	pause_panel.visible = false
	root.add_child(pause_panel)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 30)
	pause_panel.add_child(hb)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	hb.add_child(vb)
	var title := _label(48, HORIZONTAL_ALIGNMENT_CENTER)
	title.text = "Paused"
	title.label_settings.font = TITLE_FONT
	title.label_settings.font_color = BRASS
	vb.add_child(title)
	var resume := Button.new()
	resume.text = "Resume"
	resume.pressed.connect(func(): main.set_paused(false))
	vb.add_child(resume)
	for opt in [["Mouse sensitivity", "sens", 0.2, 3.0, 1.0], ["Music volume", "Music", 0.0, 1.0, 0.8], ["Sound volume", "SFX", 0.0, 1.0, 0.8]]:
		var l := _label(18, HORIZONTAL_ALIGNMENT_LEFT)
		l.text = opt[0]
		vb.add_child(l)
		var sl := HSlider.new()
		sl.min_value = opt[2]
		sl.max_value = opt[3]
		sl.step = 0.01
		sl.value = opt[4]
		sl.custom_minimum_size = Vector2(340, 24)
		var key: String = opt[1]
		sl.value_changed.connect(func(v): main.set_setting(key, v))
		vb.add_child(sl)
	var inv := CheckButton.new()
	inv.text = "Invert camera Y"
	inv.add_theme_font_size_override("font_size", 18)
	inv.button_pressed = main.settings.get("invert_y", 0.0) > 0.5
	inv.toggled.connect(func(on): main.set_setting("invert_y", 1.0 if on else 0.0))
	vb.add_child(inv)
	var lg := CheckButton.new()
	lg.text = "Low graphics (faster)"
	lg.add_theme_font_size_override("font_size", 18)
	lg.button_pressed = main.settings.get("low_gfx", 0.0) > 0.5
	lg.toggled.connect(func(on): main.set_setting("low_gfx", 1.0 if on else 0.0))
	vb.add_child(lg)
	var fs := CheckButton.new()
	fs.text = "Fullscreen (F11)"
	fs.add_theme_font_size_override("font_size", 18)
	fs.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fs.toggled.connect(func(on): main.set_fullscreen(on))
	vb.add_child(fs)
	var quit := Button.new()
	quit.text = "Save & Quit"
	quit.pressed.connect(func(): main.save_and_quit())
	vb.add_child(quit)
	for b in [resume, quit]:
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", 22)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	hb.add_child(side)
	var ptitle := _label(38, HORIZONTAL_ALIGNMENT_LEFT)
	ptitle.text = "Captain's Log"
	ptitle.label_settings.font = TITLE_FONT
	ptitle.label_settings.font_color = BRASS
	side.add_child(ptitle)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 26)
	side.add_child(cols)
	progress_label = _label(16, HORIZONTAL_ALIGNMENT_LEFT)
	cols.add_child(progress_label)
	progress_label2 = _label(16, HORIZONTAL_ALIGNMENT_LEFT)
	cols.add_child(progress_label2)
	for pl in [progress_label, progress_label2]:
		pl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		pl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var htitle := _label(28, HORIZONTAL_ALIGNMENT_LEFT)
	htitle.text = "Where to next?"
	htitle.label_settings.font = TITLE_FONT
	htitle.label_settings.font_color = BRASS
	side.add_child(htitle)
	hint_label = _label(15, HORIZONTAL_ALIGNMENT_LEFT)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.custom_minimum_size = Vector2(560, 0)
	hint_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
	side.add_child(hint_label)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F1 and main.state != "title":
		controls_label.modulate.a = 0.0 if controls_label.modulate.a > 0.5 else 1.0
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
		main.set_fullscreen(DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if event.is_action_pressed("ui_cancel") and main.state != "title":
		main.set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()


func open_dialog(speaker: String, pages: Array, options: Array = [], callback := Callable()) -> void:
	dialog_pages = pages
	dialog_page = 0
	dialog_options = options
	dialog_choice = 0
	dialog_callback = callback
	dialog_chars = 0.0
	dialog_name.text = speaker
	dialog_open = true
	dialog_panel.visible = true
	_refresh_dialog()


func _refresh_dialog() -> void:
	dialog_text.text = dialog_pages[dialog_page]
	dialog_text.visible_characters = int(dialog_chars)
	var last := dialog_page == dialog_pages.size() - 1
	var lines := []
	if last and dialog_options.size() > 0 and dialog_chars >= dialog_text.text.length():
		for i in dialog_options.size():
			lines.append(("›  " if i == dialog_choice else "    ") + str(dialog_options[i]))
	elif dialog_chars >= dialog_text.text.length():
		lines.append("                                                                                     ...")
	dialog_choices.text = "\n".join(lines)


func dialog_input(advance: bool, move: int) -> void:
	# Called by main while a dialog is open.
	var full: int = dialog_text.text.length()
	if move != 0 and dialog_options.size() > 0:
		dialog_choice = wrapi(dialog_choice + move, 0, dialog_options.size())
		main.play_sfx("tick")
	if advance:
		if dialog_chars < full:
			dialog_chars = full
		elif dialog_page < dialog_pages.size() - 1:
			dialog_page += 1
			dialog_chars = 0.0
			main.play_sfx("tick")
		else:
			dialog_open = false
			dialog_panel.visible = false
			var choice := dialog_choice if dialog_options.size() > 0 else -1
			if dialog_callback.is_valid():
				dialog_callback.call(choice)
			return
	_refresh_dialog()


func show_pause(on: bool) -> void:
	pause_panel.visible = on
	if on:
		var lines: PackedStringArray = main.progress_text().split("\n")
		var half := int(ceil(lines.size() / 2.0))
		progress_label.text = "\n".join(lines.slice(0, half))
		progress_label2.text = "\n".join(lines.slice(half))
		var hints: Array = main.pause_hints()
		hint_label.text = "\n\n".join(hints) if not hints.is_empty() else "You've done it all, sailor! Sail wherever the wind takes you."


func set_boss(boss_title: String, frac: float) -> void:
	boss_name = boss_title
	boss_frac = frac


func _label(size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font = BODY_FONT
	ls.font_size = size
	ls.font_color = PARCH
	ls.outline_size = 3
	ls.outline_color = Color(0.05, 0.04, 0.03, 0.85)
	ls.shadow_size = 5
	ls.shadow_color = Color(0, 0, 0, 0.45)
	ls.shadow_offset = Vector2(1, 3)
	l.label_settings = ls
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func hide_title() -> void:
	var tw := create_tween()
	tw.tween_property(title_box, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func(): title_box.visible = false)
	for b in title_box.get_node("Menu").get_children():
		b.disabled = true
	controls_label.visible = true
	controls_label.modulate.a = 1.0
	var tw2 := create_tween()
	tw2.tween_interval(25.0)
	tw2.tween_property(controls_label, "modulate:a", 0.0, 2.0)
	tw2.tween_callback(func(): show_message("Press F1 any time to see the controls again.", 3.0))


func show_message(text: String, duration := 3.5) -> void:
	banner.text = text
	banner_time = duration


func set_prompt(text: String) -> void:
	prompt_label.text = text


func flash(color: Color, time := 0.5) -> void:
	fade.color = color
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, time)


func _process(delta: float) -> void:
	banner_time -= delta
	banner.modulate.a = clampf(banner_time * 2.0, 0.0, 1.0) if banner_time < 0.5 else minf(banner.modulate.a + delta * 4.0, 1.0)
	glass_shown = move_toward(glass_shown, main.glass, maxf(30.0 * delta, absf(main.glass - glass_shown) * 4.0 * delta))
	glass_label.text = str(int(round(glass_shown)))
	glass_label.visible = main.state != "title"
	controls_label.visible = not dialog_open and not get_tree().paused and main.state != "title" and controls_label.modulate.a > 0.0 and not map_open
	objective_label.text = main.objective_text() if main.state != "title" and not map_open else ""
	if map_open or get_tree().paused:
		banner.modulate.a = 0.0
	if dialog_open and dialog_chars < dialog_text.text.length():
		dialog_chars += delta * 55.0
		_refresh_dialog()
	draw_layer.queue_redraw()


func _heart_poly(center: Vector2, s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		var x := 16.0 * pow(sin(a), 3)
		var y := 13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a)
		pts.append(center + Vector2(x, -y) * s)
	return pts


func _draw_map() -> void:
	var vp := draw_layer.size
	var size := minf(vp.y - 120.0, 600.0)
	var origin := Vector2((vp.x - size) * 0.5, (vp.y - size) * 0.5 + 24.0)
	var world := 520.0
	var to_map := func(p: Vector3) -> Vector2:
		return origin + Vector2((p.x / world + 0.5) * size, (p.z / world + 0.5 + 0.08) * size)
	var font: Font = BODY_FONT
	draw_layer.draw_rect(Rect2(origin - Vector2(10, 10), Vector2(size + 20, size + 20)), Color(0.35, 0.22, 0.12))
	draw_layer.draw_rect(Rect2(origin, Vector2(size, size)), Color(0.93, 0.85, 0.65))
	for i in 9:
		var f := i / 8.0
		draw_layer.draw_line(origin + Vector2(f * size, 0), origin + Vector2(f * size, size), Color(0.75, 0.65, 0.45, 0.5), 1.0)
		draw_layer.draw_line(origin + Vector2(0, f * size), origin + Vector2(size, f * size), Color(0.75, 0.65, 0.45, 0.5), 1.0)
	var sc := size / world
	for isl in main.islands:
		var c: Vector2 = to_map.call(isl.pos)
		draw_layer.draw_circle(c, isl.r * sc * 1.15 + 2.0, Color(0.55, 0.42, 0.25))
		draw_layer.draw_circle(c, isl.r * sc * 1.15, Color(0.97, 0.9, 0.65))
		draw_layer.draw_circle(c, isl.r * sc * 0.75, Color(0.5, 0.72, 0.35))
		if isl.name != "":
			draw_layer.draw_string(font, c + Vector2(-60, isl.r * sc + 18), isl.name, HORIZONTAL_ALIGNMENT_CENTER, 120, 15, Color(0.3, 0.2, 0.1))
	for p in get_tree().get_nodes_in_group("pearls"):
		var c: Vector2 = to_map.call(p.global_position)
		var pulse := 6.0 + sin(Time.get_ticks_msec() * 0.006) * 2.0
		draw_layer.draw_circle(c, pulse + 2.0, Color(0.1, 0.3, 0.28))
		draw_layer.draw_circle(c, pulse, Color(0.45, 1.0, 0.85))
	for sv in get_tree().get_nodes_in_group("salvage"):
		var c: Vector2 = to_map.call(sv.global_position)
		draw_layer.draw_string(BODY_FONT, c + Vector2(-5, 6), "x", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.7, 0.45, 0.1))
	for wp in get_tree().get_nodes_in_group("whirlpools"):
		var c: Vector2 = to_map.call(wp.global_position)
		var rr: float = wp.radius * sc
		var rot := Time.get_ticks_msec() * 0.003
		for k in 3:
			draw_layer.draw_arc(c, rr * (0.35 + k * 0.3), rot + k * 1.3, rot + k * 1.3 + PI * 1.2, 12, Color(0.2, 0.35, 0.65), 2.0)
	if is_instance_valid(main.phantom) and not main.phantom.dead:
		var c: Vector2 = to_map.call(main.phantom.global_position)
		var pr := 7.0 + sin(Time.get_ticks_msec() * 0.008) * 2.0
		draw_layer.draw_circle(c, pr + 2.0, Color(0.05, 0.2, 0.15))
		draw_layer.draw_circle(c, pr, Color(0.4, 1.0, 0.7))
		draw_layer.draw_string(font, c + Vector2(-60, 22), "Phantom Ship", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color(0.1, 0.35, 0.25))
	for ft in (get_tree().get_nodes_in_group("feathers") if main.feathers_known else []):
		if absf(ft.global_position.x) > 400.0:
			continue
		var c: Vector2 = to_map.call(ft.global_position)
		draw_layer.draw_circle(c, 4.5, Color(0.25, 0.4, 0.6))
		draw_layer.draw_circle(c, 3.0, Color(0.95, 0.97, 1.0))
	for bt in (get_tree().get_nodes_in_group("bottles") if main.letters_known else []):
		var c: Vector2 = to_map.call(bt.global_position)
		draw_layer.draw_circle(c, 5.0, Color(0.2, 0.45, 0.25))
		draw_layer.draw_circle(c, 3.5, Color(0.55, 0.9, 0.6))
	if main.treasure_chart:
		for ch in main.get_tree().get_nodes_in_group("chests"):
			if ch.opened or not ch.is_inside_tree():
				continue
			var cp: Vector3 = ch.global_position
			if absf(cp.x) > 400.0 or absf(cp.z) > 400.0 or cp.y > 100.0:
				continue
			var m: Vector2 = to_map.call(cp)
			draw_layer.draw_line(m + Vector2(-6, -6), m + Vector2(6, 6), Color(0.1, 0.08, 0.15), 5.0)
			draw_layer.draw_line(m + Vector2(-6, 6), m + Vector2(6, -6), Color(0.1, 0.08, 0.15), 5.0)
			draw_layer.draw_line(m + Vector2(-5, -5), m + Vector2(5, 5), Color(0.9, 0.2, 0.2), 3.0)
			draw_layer.draw_line(m + Vector2(-5, 5), m + Vector2(5, -5), Color(0.9, 0.2, 0.2), 3.0)
	if is_instance_valid(main.flagship) and not main.flagship_beaten:
		var fc: Vector2 = to_map.call(main.flagship.global_position)
		draw_layer.draw_colored_polygon(PackedVector2Array([fc + Vector2(-9, -2), fc + Vector2(9, -2), fc + Vector2(6, 4), fc + Vector2(-6, 4)]), Color(0.35, 0.18, 0.1))
		draw_layer.draw_colored_polygon(PackedVector2Array([fc + Vector2(-1, -3), fc + Vector2(-1, -13), fc + Vector2(7, -5)]), Color(0.85, 0.15, 0.15))
		draw_layer.draw_string(font, fc + Vector2(-100, 20), "Crimson Maw", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color(0.6, 0.12, 0.12))
	if main.wanted_active != "":
		var wi: Dictionary = main.wanted_info(main.wanted_active)
		if not wi.is_empty():
			var wc: Vector2 = to_map.call(wi.lair)
			draw_layer.draw_line(wc + Vector2(-8, -8), wc + Vector2(8, 8), Color(0.08, 0.06, 0.06), 6.0)
			draw_layer.draw_line(wc + Vector2(-8, 8), wc + Vector2(8, -8), Color(0.08, 0.06, 0.06), 6.0)
			draw_layer.draw_string(font, wc + Vector2(-80, 24), str(wi.ship), HORIZONTAL_ALIGNMENT_CENTER, 160, 14, Color(0.12, 0.08, 0.08))
	if is_instance_valid(main.squall):
		var sqc: Vector2 = to_map.call(main.squall.global_position)
		var sqr: float = main.squall.radius * sc
		for k in 5:
			var ang := k * TAU / 5.0 + Time.get_ticks_msec() * 0.0004
			draw_layer.draw_circle(sqc + Vector2(cos(ang), sin(ang)) * sqr * 0.45, sqr * 0.5, Color(0.25, 0.27, 0.32, 0.35))
		draw_layer.draw_string(font, sqc + Vector2(-60, 5), "Squall", HORIZONTAL_ALIGNMENT_CENTER, 120, 15, Color(0.15, 0.16, 0.22))
	if main.caches and main.caches.active():
		var xc: Vector2 = to_map.call(main.caches.dig_pos())
		draw_layer.draw_line(xc + Vector2(-6, -6), xc + Vector2(6, 6), Color(0.3, 0.1, 0.05), 5.0)
		draw_layer.draw_line(xc + Vector2(-6, 6), xc + Vector2(6, -6), Color(0.3, 0.1, 0.05), 5.0)
		draw_layer.draw_line(xc + Vector2(-5, -5), xc + Vector2(5, 5), Color(0.95, 0.35, 0.2), 3.0)
		draw_layer.draw_line(xc + Vector2(-5, 5), xc + Vector2(5, -5), Color(0.95, 0.35, 0.2), 3.0)
		draw_layer.draw_string(font, xc + Vector2(-60, -12), "Cache", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color(0.5, 0.18, 0.08))
	if main.cargo and main.cargo.active():
		var gc: Vector2 = to_map.call(main.cargo.target_pos())
		var gp := 8.0 + sin(Time.get_ticks_msec() * 0.007) * 2.0
		draw_layer.draw_arc(gc, gp + 2.0, 0.0, TAU, 24, Color(0.35, 0.22, 0.05), 4.0)
		draw_layer.draw_arc(gc, gp, 0.0, TAU, 24, Color(1.0, 0.78, 0.3), 3.0)
		draw_layer.draw_string(font, gc + Vector2(-60, -14), "Deliver", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color(0.55, 0.32, 0.05))
	var cw: Vector2 = to_map.call(main.TidecoilScript.LAIR)
	draw_layer.draw_arc(cw, main.TidecoilScript.LAIR_R * sc, 0.0, TAU, 32, Color(0.3, 0.3, 0.38), 2.0)
	draw_layer.draw_string(font, cw + Vector2(-60, 4), "Coilwater", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color(0.25, 0.25, 0.35))
	if not main.tide_slain:
		draw_layer.draw_string(font, cw + Vector2(-60, -12), "~ serpent ~", HORIZONTAL_ALIGNMENT_CENTER, 120, 12, Color(0.6, 0.15, 0.15))
	if main.storm_clouds.size() > 0:
		var c: Vector2 = to_map.call(main.STORM_CENTER)
		draw_layer.draw_string(font, c + Vector2(-60, -26), "! DANGER !", HORIZONTAL_ALIGNMENT_CENTER, 120, 16, Color(0.7, 0.1, 0.1))
	var p: Node3D = main.boat if main.player.in_boat else main.player
	var pc: Vector2 = to_map.call(p.global_position)
	var f3: Vector3 = main.boat.forward() if main.player.in_boat else main.player.facing
	var fd := Vector2(f3.x, f3.z).normalized()
	var side := Vector2(-fd.y, fd.x)
	draw_layer.draw_colored_polygon(PackedVector2Array([pc + fd * 12, pc - fd * 7 + side * 7, pc - fd * 7 - side * 7]), Color(0.85, 0.15, 0.15))
	var bc: Vector2 = to_map.call(main.boat.global_position)
	if not main.player.in_boat:
		draw_layer.draw_circle(bc, 4.0, Color(0.45, 0.28, 0.15))
	draw_layer.draw_string_outline(font, origin + Vector2(0, -22), "SEA CHART", HORIZONTAL_ALIGNMENT_CENTER, size, 28, 8, INK)
	draw_layer.draw_string(font, origin + Vector2(0, -22), "SEA CHART", HORIZONTAL_ALIGNMENT_CENTER, size, 28, Color.WHITE)
	draw_layer.draw_string(font, origin + Vector2(12, 24), "N ^", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.6, 0.15, 0.15))
	draw_layer.draw_string(font, origin + Vector2(0, size - 12), ("Gold ring: cargo drop   " if main.cargo and main.cargo.active() else "") + "Teal: Lodestones   Green: letters   x: sunken treasure   Red: you" + ("   Red X: chests" if main.treasure_chart else "") + "   (M closes)", HORIZONTAL_ALIGNMENT_CENTER, size, 15, Color(0.3, 0.2, 0.1))


func _draw_hud() -> void:
	if main.state == "title":
		return
	var z: float = main.cam_rig.zoom
	if z > 0.01:
		var vp := draw_layer.size
		var r := minf(vp.x, vp.y) * lerpf(0.9, 0.46, z)
		var w := vp.length()
		draw_layer.draw_arc(vp * 0.5, r + w * 0.5, 0.0, TAU, 96, Color(0.02, 0.02, 0.04, z), w)
		draw_layer.draw_arc(vp * 0.5, r, 0.0, TAU, 96, Color(0.55, 0.4, 0.2, z), 10.0)
		draw_layer.draw_line(vp * 0.5 - Vector2(14, 0), vp * 0.5 + Vector2(14, 0), Color(1, 1, 1, 0.5 * z), 2.0)
		draw_layer.draw_line(vp * 0.5 - Vector2(0, 14), vp * 0.5 + Vector2(0, 14), Color(1, 1, 1, 0.5 * z), 2.0)
	if map_open:
		_draw_map()
	_draw_backdrop(banner, 26, banner.modulate.a)
	_draw_backdrop(prompt_label, 24, 1.0)
	var p = main.player
	var stack_y := _draw_health(p)
	_draw_coin(Vector2(40, stack_y + 22), 13.0)
	glass_label.position = Vector2(62, stack_y + 4)
	var iy := stack_y + 64.0
	if main.bottles.size() > 0 and not main.bottle_reward:
		var bp := Vector2(40, iy)
		draw_layer.draw_rect(Rect2(bp - Vector2(7, 13), Vector2(14, 26)), INK)
		draw_layer.draw_rect(Rect2(bp - Vector2(5, 11), Vector2(10, 22)), Color(0.45, 0.7, 0.55))
		draw_layer.draw_rect(Rect2(bp - Vector2(3, 17), Vector2(6, 6)), Color(0.6, 0.42, 0.25))
		_hud_text(bp + Vector2(22, 8), "%d / %d" % [main.bottles.size(), main.BOTTLES_TOTAL], 20, PARCH)
		iy += 40.0
	if main.has_bombs:
		var bc := Vector2(40, iy)
		draw_layer.draw_circle(bc, 13, INK)
		draw_layer.draw_circle(bc, 10.5, Color(0.2, 0.2, 0.22))
		draw_layer.draw_circle(bc + Vector2(-3.5, -3.5), 3.0, Color(1, 1, 1, 0.35))
		draw_layer.draw_line(bc + Vector2(6, -9), bc + Vector2(10, -16), Color(0.75, 0.65, 0.45), 3.0)
		draw_layer.draw_circle(bc + Vector2(11, -17), 3.0, Color(1.0, 0.7, 0.25))
		_hud_text(bc + Vector2(22, 8), str(main.bombs), 20, PARCH if main.bombs > 0 else Color(1.0, 0.5, 0.45))
	if main.state == "play" and not map_open:
		_draw_item_bar()
		if not p.in_boat:
			_draw_weapon(p)
	var lt: Node3D = main.lock_target
	if lt != null and is_instance_valid(lt):
		var cam := get_viewport().get_camera_3d()
		var sz: float = lt.size if "size" in lt else 1.0
		var wp: Vector3 = lt.global_position + Vector3.UP * (float(lt.get_meta("hit_offset", 0.6 * sz)) + 0.9 * sz + 0.6)
		if cam and not cam.is_position_behind(wp):
			var sp := cam.unproject_position(wp)
			var spin := Time.get_ticks_msec() * 0.003
			var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.01) * 0.12
			for k in 3:
				var a := spin + k * TAU / 3.0
				var dirv := Vector2(cos(a), sin(a))
				var side := Vector2(-dirv.y, dirv.x)
				var tip := sp + dirv * 16.0 * pulse
				var base := sp + dirv * 32.0 * pulse
				var tri := PackedVector2Array([tip, base + side * 9.0, base - side * 9.0])
				var tri_o := PackedVector2Array([tip - dirv * 3.0, base + side * 13.0 + dirv * 2.0, base - side * 13.0 + dirv * 2.0])
				draw_layer.draw_colored_polygon(tri_o, Color(0.1, 0.08, 0.15))
				draw_layer.draw_colored_polygon(tri, Color(1.0, 0.8, 0.25))
	var vp := draw_layer.size
	# Lodestones collected: brass sockets with a glowing rune stone.
	for i in main.PEARLS_TOTAL:
		var c := Vector2(vp.x - 40 - (main.PEARLS_TOTAL - 1 - i) * 40, 38)
		draw_layer.draw_circle(c, 15, INK)
		draw_layer.draw_arc(c, 13, 0, TAU, 24, BRASS.darkened(0.2), 3.0)
		if i < main.pearls:
			var stone := PackedVector2Array([c + Vector2(-6, -9), c + Vector2(5, -10), c + Vector2(9, -1), c + Vector2(6, 9), c + Vector2(-5, 9), c + Vector2(-9, 1)])
			draw_layer.draw_colored_polygon(stone, Color(0.22, 0.24, 0.28))
			draw_layer.draw_line(c + Vector2(-7, -3), c + Vector2(8, -4), Color(0.45, 1.0, 0.85), 2.0)
			draw_layer.draw_line(c + Vector2(-6, 4), c + Vector2(7, 3), Color(0.45, 1.0, 0.85), 2.0)
	_hud_text(Vector2(vp.x - 200, 74), "LODESTONES", 15, BRASS, HORIZONTAL_ALIGNMENT_RIGHT, 180)
	_draw_compass(Vector2(vp.x - 92, vp.y - 92), p)

	if boss_name != "":
		var bw := 560.0
		var pos := Vector2((vp.x - bw) * 0.5, vp.y - 120)
		draw_layer.draw_rect(Rect2(pos - Vector2(5, 5), Vector2(bw + 10, 26)), INK)
		draw_layer.draw_rect(Rect2(pos - Vector2(3, 3), Vector2(bw + 6, 22)), BRASS.darkened(0.3), false, 2.0)
		draw_layer.draw_rect(Rect2(pos, Vector2(bw, 16)), Color(0.2, 0.09, 0.08))
		draw_layer.draw_rect(Rect2(pos, Vector2(bw * boss_frac, 16)), BLOOD)
		draw_layer.draw_rect(Rect2(pos, Vector2(bw * boss_frac, 4)), BLOOD.lightened(0.3))
		draw_layer.draw_string_outline(TITLE_FONT, pos + Vector2(0, -12), boss_name, HORIZONTAL_ALIGNMENT_CENTER, bw, 30, 5, INK)
		draw_layer.draw_string(TITLE_FONT, pos + Vector2(0, -12), boss_name, HORIZONTAL_ALIGNMENT_CENTER, bw, 30, PARCH)


func _hud_text(pos: Vector2, text: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_layer.draw_string_outline(BODY_FONT, pos, text, align, width, size, 4, Color(0.04, 0.03, 0.02, 0.85 * col.a))
	draw_layer.draw_string(BODY_FONT, pos, text, align, width, size, col)


func _draw_backdrop(l: Label, size: int, alpha: float) -> void:
	## A dark ink strip with brass edges behind a line of text.
	if alpha <= 0.01 or l.text.strip_edges() == "" or not l.visible:
		return
	var w := l.size.x
	var ts: Vector2 = BODY_FONT.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, w, size)
	var cx := l.global_position.x + w * 0.5
	var top: float = l.global_position.y + (l.size.y - ts.y) * 0.5 if l == prompt_label else l.global_position.y
	var rect := Rect2(Vector2(cx - ts.x * 0.5 - 26, top - 6), Vector2(ts.x + 52, ts.y + 12))
	draw_layer.draw_rect(rect, Color(0.05, 0.045, 0.04, 0.72 * alpha))
	draw_layer.draw_line(rect.position, rect.position + Vector2(rect.size.x, 0), Color(BRASS.r, BRASS.g, BRASS.b, 0.8 * alpha), 2.0)
	draw_layer.draw_line(rect.position + Vector2(0, rect.size.y), rect.end, Color(BRASS.r, BRASS.g, BRASS.b, 0.8 * alpha), 2.0)


func _draw_health(p) -> float:
	## A segmented health bar in a brass frame. Each segment is 2 health.
	var segs := int(ceil(p.max_health / 2.0))
	var seg_w := 30.0
	var gap := 4.0
	var per_row := 10
	var rows := int(ceil(segs / float(per_row)))
	var origin := Vector2(24, 22)
	var low: bool = p.health <= 2
	var pulse := absf(sin(Time.get_ticks_msec() * 0.008)) if low else 0.0
	for r in rows:
		var n := mini(per_row, segs - r * per_row)
		var y := origin.y + r * 24.0
		var w := n * (seg_w + gap) - gap
		draw_layer.draw_rect(Rect2(Vector2(origin.x - 5, y - 5), Vector2(w + 10, 26)), INK)
		draw_layer.draw_rect(Rect2(Vector2(origin.x - 3, y - 3), Vector2(w + 6, 22)), BRASS.darkened(0.35), false, 2.0)
		for k in n:
			var i := r * per_row + k
			var x := origin.x + k * (seg_w + gap)
			var rect := Rect2(Vector2(x, y), Vector2(seg_w, 16))
			draw_layer.draw_rect(rect, Color(0.2, 0.09, 0.08))
			var hp: int = p.health - i * 2
			if hp > 0:
				var fw := seg_w if hp >= 2 else seg_w * 0.5
				var col := BLOOD.lerp(Color(1.0, 0.45, 0.35), pulse * 0.6)
				draw_layer.draw_rect(Rect2(rect.position, Vector2(fw, 16)), col)
				draw_layer.draw_rect(Rect2(rect.position, Vector2(fw, 4)), col.lightened(0.3))
				draw_layer.draw_rect(Rect2(rect.position + Vector2(0, 12), Vector2(fw, 4)), col.darkened(0.3))
	return origin.y + rows * 24.0 + 10.0


func _draw_coin(c: Vector2, r: float) -> void:
	draw_layer.draw_circle(c, r + 2.5, INK)
	draw_layer.draw_circle(c, r, Color(0.86, 0.66, 0.24))
	draw_layer.draw_arc(c, r * 0.72, 0, TAU, 20, Color(0.62, 0.44, 0.14), 2.0)
	draw_layer.draw_line(c + Vector2(-r * 0.3, -r * 0.35), c + Vector2(-r * 0.3, r * 0.35), Color(0.62, 0.44, 0.14), 2.5)
	draw_layer.draw_arc(c + Vector2(-r * 0.3, 0), r * 0.35, -PI * 0.5, PI * 0.5, 10, Color(0.62, 0.44, 0.14), 2.5)
	draw_layer.draw_arc(c + Vector2(-r * 0.25, -r * 0.25), r * 0.55, PI, PI * 1.5, 8, Color(1, 0.95, 0.75, 0.7), 2.0)


func _draw_compass(cc: Vector2, p) -> void:
	var yaw: float = main.cam_rig.yaw
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var to2 := func(v: Vector3) -> Vector2: return Vector2(v.dot(right), -v.dot(fwd))
	draw_layer.draw_circle(cc, 64, Color(0, 0, 0, 0.35))
	draw_layer.draw_circle(cc, 60, INK)
	draw_layer.draw_arc(cc, 58, 0, TAU, 48, BRASS, 3.0)
	draw_layer.draw_arc(cc, 50, 0, TAU, 48, BRASS.darkened(0.45), 1.0)
	for k in 16:
		var a: Vector2 = to2.call(Vector3(sin(k * TAU / 16.0), 0, -cos(k * TAU / 16.0)))
		var l := 8.0 if k % 4 == 0 else 4.0
		draw_layer.draw_line(cc + a * 50, cc + a * (50 - l), BRASS.darkened(0.2), 2.0)
	var north: Vector2 = to2.call(Vector3(0, 0, -1))
	_hud_text(cc + north * 38 + Vector2(-20, 7), "N", 18, Color(0.9, 0.35, 0.25), HORIZONTAL_ALIGNMENT_CENTER, 40)
	# Wind: a streaming pennant blowing the way the wind goes.
	var wd: Vector2 = (to2.call(main.wind_dir) as Vector2).normalized()
	var side := Vector2(-wd.y, wd.x)
	var t := Time.get_ticks_msec() * 0.006
	var pts := PackedVector2Array()
	for k in 7:
		var f := k / 6.0
		pts.append(cc - wd * 30 + wd * f * 64 + side * sin(t + f * 5.0) * 4.0 * f)
	draw_layer.draw_polyline(pts, Color(0.92, 0.94, 0.95, 0.9), 5.0)
	draw_layer.draw_colored_polygon(PackedVector2Array([cc + wd * 40, cc + wd * 26 + side * 9, cc + wd * 26 - side * 9]), Color(0.92, 0.94, 0.95))
	if p.in_boat:
		var b = main.boat
		var bd: Vector2 = (to2.call(b.forward()) as Vector2).normalized()
		var bs := Vector2(-bd.y, bd.x)
		draw_layer.draw_colored_polygon(PackedVector2Array([cc + bd * 22, cc - bd * 14 + bs * 7, cc - bd * 9, cc - bd * 14 - bs * 7]), Color(0.86, 0.66, 0.24))
		# Sail and speed readout, left of the compass.
		var bx := cc + Vector2(-150, -36)
		draw_layer.draw_rect(Rect2(bx - Vector2(10, 22), Vector2(78, 100)), Color(INK.r, INK.g, INK.b, 0.75))
		draw_layer.draw_rect(Rect2(bx - Vector2(10, 22), Vector2(78, 100)), BRASS.darkened(0.35), false, 2.0)
		_hud_text(bx + Vector2(0, -4), "SAIL", 15, BRASS)
		for k in 2:
			var on: bool = b.sail_level > k
			draw_layer.draw_rect(Rect2(bx + Vector2(k * 30, 4), Vector2(24, 14)), Color(0.9, 0.85, 0.72) if on else Color(0.25, 0.22, 0.2))
		var eff: float = b.sail_efficiency()
		var trim := "GOOD WIND" if eff > 0.9 else ("FAIR" if eff > 0.5 else "IN IRONS")
		if b.anchored:
			trim = "ANCHORED"
		_hud_text(bx + Vector2(0, 40), trim, 14, Color(0.9, 0.5, 0.4) if trim == "IN IRONS" or trim == "ANCHORED" else PARCH)
		_hud_text(bx + Vector2(0, 66), "%d kn" % int(round(absf(b.speed) * 1.2)), 20, PARCH)
		# Hull: water in the hold, open holes, planks to patch them.
		var hx := bx + Vector2(0, -112)
		var alarm: bool = not b.holes.is_empty() and fmod(Time.get_ticks_msec() * 0.003, 1.0) < 0.5
		draw_layer.draw_rect(Rect2(hx - Vector2(10, 22), Vector2(78, 100)), Color(INK.r, INK.g, INK.b, 0.75))
		draw_layer.draw_rect(Rect2(hx - Vector2(10, 22), Vector2(78, 100)), BLOOD if alarm else BRASS.darkened(0.35), false, 2.0)
		_hud_text(hx + Vector2(0, -4), "HULL", 15, BRASS)
		var bar := Rect2(hx + Vector2(46, -14), Vector2(12, 84))
		draw_layer.draw_rect(bar, Color(0.2, 0.15, 0.1))
		var wh: float = bar.size.y * b.water
		draw_layer.draw_rect(Rect2(bar.position + Vector2(0, bar.size.y - wh), Vector2(bar.size.x, wh)), Color(0.25, 0.6, 0.75) if b.water < 0.7 else BLOOD)
		draw_layer.draw_rect(bar, BRASS.darkened(0.3), false, 1.5)
		_hud_text(hx + Vector2(0, 22), "%d" % b.holes.size(), 20, BLOOD.lightened(0.3) if b.holes.size() > 0 else PARCH)
		_hud_text(hx + Vector2(0, 36), "holes", 12, PARCH)
		_hud_text(hx + Vector2(0, 60), "%d" % main.planks, 20, PARCH)
		_hud_text(hx + Vector2(0, 74), "planks", 12, PARCH)
		var sx := hx + Vector2(0, -60)
		draw_layer.draw_rect(Rect2(sx - Vector2(10, 22), Vector2(78, 50)), Color(INK.r, INK.g, INK.b, 0.75))
		var shot_col: Color = PARCH if main.ammo == "round" else (Color(1.0, 0.6, 0.25) if main.ammo == "fire" else Color(0.75, 0.85, 0.95))
		draw_layer.draw_rect(Rect2(sx - Vector2(10, 22), Vector2(78, 50)), shot_col.darkened(0.3) if main.ammo != "round" else BRASS.darkened(0.35), false, 2.0)
		_hud_text(sx + Vector2(0, -4), "SHOT  B", 13, BRASS)
		_hud_text(sx + Vector2(0, 18), main.ammo_label(), 14, shot_col)
		if map_open:
			pass
		elif main.patch_timer >= 0.0:
			var c2 := vp_center()
			draw_layer.draw_arc(c2, 30, -PI * 0.5, -PI * 0.5 + TAU * clampf(main.patch_timer / 1.1, 0.0, 1.0), 32, BRASS, 5.0)
			_hud_text(c2 + Vector2(-80, 56), "Patching...", 18, PARCH, HORIZONTAL_ALIGNMENT_CENTER, 160)
		elif b.bailing:
			var c4 := vp_center()
			_hud_text(c4 + Vector2(-160, 160), "Bailing..." if main.planks == 0 and not b.holes.is_empty() else "Bailing out the water...", 20, PARCH, HORIZONTAL_ALIGNMENT_CENTER, 320)
		elif not b.holes.is_empty():
			var c3 := vp_center()
			_hud_text(c3 + Vector2(-160, 160), "Hold H to patch a hole" if main.planks > 0 else "No planks! Hold H to bail", 20, PARCH if alarm else BRASS, HORIZONTAL_ALIGNMENT_CENTER, 320)


func _draw_weapon(p) -> void:
	var w = main.weapons
	if not w.has_any():
		return
	var vp := draw_layer.size
	var frac: float = w.reload_frac()
	if p.aiming:
		var c := vp * 0.5
		var col := Color(1, 1, 1, 0.9) if frac >= 1.0 else Color(1, 0.75, 0.5, 0.7)
		var gap: float = 7.0 + (1.0 - frac) * 8.0 + w.flash * 40.0
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_layer.draw_line(c + d * gap, c + d * (gap + 12.0), Color(0, 0, 0, 0.55), 5.0)
			draw_layer.draw_line(c + d * gap, c + d * (gap + 12.0), col, 2.5)
		draw_layer.draw_circle(c, 2.0, col)
		if frac < 1.0:
			draw_layer.draw_arc(c, 22.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 24, Color(1.0, 0.8, 0.45, 0.8), 3.0)
	# Gun card, bottom right, left of the compass.
	var box := Rect2(Vector2(vp.x - 330, vp.y - 66), Vector2(170, 50))
	draw_layer.draw_rect(box, Color(INK.r, INK.g, INK.b, 0.78))
	draw_layer.draw_rect(box, BRASS.darkened(0.3), false, 2.0)
	_hud_text(box.position + Vector2(12, 22), w.label(w.current).to_upper(), 16, PARCH if frac >= 1.0 else Color(PARCH.r, PARCH.g, PARCH.b, 0.6))
	draw_layer.draw_rect(Rect2(box.position + Vector2(12, 32), Vector2(146, 6)), Color(0.2, 0.18, 0.15))
	draw_layer.draw_rect(Rect2(box.position + Vector2(12, 32), Vector2(146 * frac, 6)), BRASS if frac >= 1.0 else Color(0.8, 0.5, 0.3))
	if w.owned.size() > 1:
		var n: int = w.ORDER.find(w.current) + 1
		_hud_text(box.position + Vector2(140, 22), str(n), 14, BRASS)
	if not p.aiming:
		_hud_text(box.position + Vector2(0, -8), "Right click: aim", 13, Color(PARCH.r, PARCH.g, PARCH.b, 0.55))


func _draw_item_bar() -> void:
	var p = main.player
	var items: Array = []
	if main.has_boomerang:
		items.append(["boomerang", "Q", not p.in_boat and main.boomerang_node == null])
	if main.has_grapple:
		items.append(["grapple", "X", not p.in_boat and not main.grapple.busy()])
	if main.fort_freed:
		items.append(["spyglass", "Z", true])
	if main.has_conch:
		items.append(["conch", "T", p.in_boat])
	if main.tonics > 0:
		items.append(["tonic", "x%d" % main.tonics, true])
	if items.is_empty():
		return
	var vp := draw_layer.size
	var font: Font = BODY_FONT
	var x := vp.x - 380.0 - (items.size() - 1) * 62.0
	var y := vp.y - 70.0
	for it in items:
		var c := Vector2(x, y)
		var ready: bool = it[2]
		var a := 1.0 if ready else 0.4
		draw_layer.draw_rect(Rect2(c - Vector2(25, 25), Vector2(50, 50)), Color(INK.r, INK.g, INK.b, 0.82))
		draw_layer.draw_rect(Rect2(c - Vector2(22, 22), Vector2(44, 44)), Color(0.85, 0.78, 0.62, 0.9 * a))
		draw_layer.draw_rect(Rect2(c - Vector2(25, 25), Vector2(50, 50)), Color(BRASS.r, BRASS.g, BRASS.b, a), false, 2.0)
		match it[0]:
			"boomerang":
				var col := Color(0.25, 0.45, 0.85, a)
				draw_layer.draw_polyline(PackedVector2Array([c + Vector2(-12, -8), c + Vector2(0, 8), c + Vector2(12, -8)]), Color(0.1, 0.08, 0.15, a), 9.0)
				draw_layer.draw_polyline(PackedVector2Array([c + Vector2(-12, -8), c + Vector2(0, 8), c + Vector2(12, -8)]), col, 5.5)
			"grapple":
				var col := Color(0.45, 0.45, 0.5, a)
				draw_layer.draw_line(c + Vector2(0, -14), c + Vector2(0, 6), Color(0.45, 0.3, 0.15, a), 3.0)
				draw_layer.draw_arc(c + Vector2(0, 6), 7.0, 0.0, PI, 10, col, 4.0)
				draw_layer.draw_line(c + Vector2(-7, 6), c + Vector2(-9, 1), col, 4.0)
				draw_layer.draw_arc(c + Vector2(0, -14), 3.5, 0.0, TAU, 10, Color(0.95, 0.75, 0.3, a), 2.5)
			"spyglass":
				var tube := PackedVector2Array([c + Vector2(-13, 7), c + Vector2(9, -9), c + Vector2(12, -4), c + Vector2(-10, 12)])
				draw_layer.draw_colored_polygon(tube, Color(0.8, 0.6, 0.25, a))
				draw_layer.draw_polyline(PackedVector2Array([tube[0], tube[1], tube[2], tube[3], tube[0]]), Color(0.1, 0.08, 0.15, a), 2.0)
				draw_layer.draw_circle(c + Vector2(11, -7), 3.5, Color(0.6, 0.85, 1.0, a))
			"conch":
				draw_layer.draw_circle(c + Vector2(2, 2), 11, Color(1.0, 0.7, 0.75, a))
				draw_layer.draw_arc(c + Vector2(2, 2), 6.5, 0.0, PI * 1.5, 10, Color(0.75, 0.4, 0.45, a), 2.5)
				draw_layer.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -6), c + Vector2(-14, -14), c + Vector2(-2, -10)]), Color(1.0, 0.85, 0.85, a))
			"tonic":
				draw_layer.draw_circle(c + Vector2(0, 4), 10, Color(0.1, 0.08, 0.15, a))
				draw_layer.draw_circle(c + Vector2(0, 4), 8, Color(1.0, 0.45, 0.6, a))
				draw_layer.draw_rect(Rect2(c + Vector2(-4, -12), Vector2(8, 9)), Color(0.75, 0.9, 0.95, a))
				draw_layer.draw_rect(Rect2(c + Vector2(-5, -15), Vector2(10, 4)), Color(0.55, 0.35, 0.2, a))
				draw_layer.draw_circle(c + Vector2(-3, 1), 2.5, Color(1, 1, 1, 0.8 * a))
		var key: String = it[1]
		var kp := c + Vector2(-6, 42)
		draw_layer.draw_string_outline(font, kp, key, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, INK)
		draw_layer.draw_string(font, kp, key, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, a))
		x += 62.0


func vp_center() -> Vector2:
	return draw_layer.size * 0.5
