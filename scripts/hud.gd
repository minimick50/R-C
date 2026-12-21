extends CanvasLayer
## On-screen display: hearts, sea glass, pearls, wind compass, messages.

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
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	draw_layer = Control.new()
	draw_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	draw_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw_layer.draw.connect(_draw_hud)
	root.add_child(draw_layer)

	glass_label = _label(30, HORIZONTAL_ALIGNMENT_LEFT)
	glass_label.position = Vector2(62, 72)
	root.add_child(glass_label)

	prompt_label = _label(26, HORIZONTAL_ALIGNMENT_CENTER)
	prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.offset_left = -400
	prompt_label.offset_right = 400
	prompt_label.offset_top = -90
	prompt_label.offset_bottom = -50
	root.add_child(prompt_label)

	banner = _label(32, HORIZONTAL_ALIGNMENT_CENTER)
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.offset_left = -560
	banner.offset_right = 560
	banner.offset_top = 110
	banner.offset_bottom = 330
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.modulate.a = 0.0
	root.add_child(banner)

	controls_label = _label(18, HORIZONTAL_ALIGNMENT_LEFT)
	controls_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	controls_label.offset_left = 20
	controls_label.offset_top = -225
	controls_label.offset_right = 520
	controls_label.offset_bottom = -16
	controls_label.text = "WASD move   Mouse look   Space jump\nLeft click / J  sword (3-hit combo, hold to charge a spin)\nShift  roll   F  shield (hold)   C  lock on   E  talk / interact / board boat\nQ / Right click  boomerang   G  bomb   Z  spyglass   X  grapple\nIn the boat: W sail, A/D steer, R call wind, Click cannon, T conch\nM  sea chart\nEsc  pause menu      F1  show / hide this list"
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
	var t := _label(96, HORIZONTAL_ALIGNMENT_CENTER)
	t.text = "GALE ISLES"
	t.label_settings.outline_size = 22
	t.label_settings.font_color = Color(1.0, 0.95, 0.75)
	t.label_settings.outline_color = Color(0.1, 0.25, 0.55)
	title_box.add_child(t)
	var sub := _label(28, HORIZONTAL_ALIGNMENT_CENTER)
	sub.text = "A tale of wind and sea"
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
		b.add_theme_stylebox_override("normal", _button_style(Color(0.1, 0.25, 0.55, 0.85)))
		b.add_theme_stylebox_override("hover", _button_style(Color(0.2, 0.4, 0.8, 0.95)))
		b.add_theme_stylebox_override("focus", _button_style(Color(0.25, 0.5, 0.9, 0.95)))
		b.add_theme_stylebox_override("pressed", _button_style(Color(0.08, 0.2, 0.45, 0.95)))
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
	sb.border_color = Color(0.95, 0.85, 0.55)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	return sb


func _panel_style(bg: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.95, 0.85, 0.55)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 16
	sb.content_margin_bottom = 18
	return sb


func _build_dialog() -> void:
	dialog_panel = PanelContainer.new()
	dialog_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.14, 0.3, 0.92)))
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
	dialog_name = _label(24, HORIZONTAL_ALIGNMENT_LEFT)
	dialog_name.label_settings.font_color = Color(1.0, 0.85, 0.45)
	vb.add_child(dialog_name)
	dialog_text = _label(22, HORIZONTAL_ALIGNMENT_LEFT)
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_text.custom_minimum_size = Vector2(820, 0)
	dialog_text.label_settings.outline_size = 0
	vb.add_child(dialog_text)
	dialog_choices = _label(22, HORIZONTAL_ALIGNMENT_LEFT)
	dialog_choices.label_settings.outline_size = 0
	dialog_choices.label_settings.font_color = Color(0.75, 0.9, 1.0)
	vb.add_child(dialog_choices)


func _build_pause() -> void:
	pause_panel = PanelContainer.new()
	pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.14, 0.3, 0.95)))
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
	var title := _label(40, HORIZONTAL_ALIGNMENT_CENTER)
	title.text = "Paused"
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
	var ptitle := _label(30, HORIZONTAL_ALIGNMENT_LEFT)
	ptitle.text = "Adventure Log"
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
	var htitle := _label(22, HORIZONTAL_ALIGNMENT_LEFT)
	htitle.text = "Where to next?"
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
			lines.append(("▶ " if i == dialog_choice else "    ") + str(dialog_options[i]))
	elif dialog_chars >= dialog_text.text.length():
		lines.append("                                                                              ▼")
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
	ls.font_size = size
	ls.font_color = Color.WHITE
	ls.outline_size = 8
	ls.outline_color = Color(0.08, 0.12, 0.25)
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
	var font := ThemeDB.fallback_font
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
		draw_layer.draw_circle(c, pulse + 2.0, Color(0.2, 0.3, 0.5))
		draw_layer.draw_circle(c, pulse, Color(0.75, 0.92, 1.0))
	for sv in get_tree().get_nodes_in_group("salvage"):
		var c: Vector2 = to_map.call(sv.global_position)
		draw_layer.draw_string(ThemeDB.fallback_font, c + Vector2(-5, 6), "x", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.7, 0.45, 0.1))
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
	draw_layer.draw_string_outline(font, origin + Vector2(0, -22), "SEA CHART", HORIZONTAL_ALIGNMENT_CENTER, size, 28, 8, Color(0.08, 0.12, 0.25))
	draw_layer.draw_string(font, origin + Vector2(0, -22), "SEA CHART", HORIZONTAL_ALIGNMENT_CENTER, size, 28, Color.WHITE)
	draw_layer.draw_string(font, origin + Vector2(12, 24), "N ^", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.6, 0.15, 0.15))
	draw_layer.draw_string(font, origin + Vector2(0, size - 12), "Blue: Wind Pearls   Green: letters   x: sunken treasure   Red: you" + ("   Red X: chests" if main.treasure_chart else "") + "   (M closes)", HORIZONTAL_ALIGNMENT_CENTER, size, 15, Color(0.3, 0.2, 0.1))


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
	var p = main.player
	# Hearts: each heart is 2 health.
	var hearts := int(ceil(p.max_health / 2.0))
	var per_row := 7
	var extra_y := float((hearts - 1) / per_row) * 42.0
	glass_label.position = Vector2(62, 72 + extra_y)
	for i in hearts:
		var c := Vector2(40 + (i % per_row) * 46, 40 + (i / per_row) * 42)
		var hp_left: int = p.health - i * 2
		var pulse := 1.0
		if p.health <= 2 and hp_left > 0:
			pulse = 1.0 + absf(sin(Time.get_ticks_msec() * 0.008)) * 0.18
		var poly := _heart_poly(c, 1.2 * pulse)
		var outline := _heart_poly(c, 1.45 * pulse)
		draw_layer.draw_colored_polygon(outline, Color(0.1, 0.08, 0.15))
		draw_layer.draw_colored_polygon(poly, Color(0.3, 0.25, 0.35))
		var hp: int = p.health - i * 2
		if hp >= 2:
			draw_layer.draw_colored_polygon(poly, Color(0.95, 0.2, 0.3))
		elif hp == 1:
			var left := PackedVector2Array([c + Vector2(-40, -40), c + Vector2(0, -40), c + Vector2(0, 40), c + Vector2(-40, 40)])
			for half in Geometry2D.intersect_polygons(poly, left):
				draw_layer.draw_colored_polygon(half, Color(0.95, 0.2, 0.3))
	# Sea glass icon.
	var g := Vector2(38, 92 + extra_y)
	var gem := PackedVector2Array([g + Vector2(0, -16), g + Vector2(10, 0), g + Vector2(0, 16), g + Vector2(-10, 0)])
	draw_layer.draw_colored_polygon(PackedVector2Array([g + Vector2(0, -20), g + Vector2(13, 0), g + Vector2(0, 20), g + Vector2(-13, 0)]), Color(0.1, 0.08, 0.15))
	draw_layer.draw_colored_polygon(gem, Color(0.35, 0.95, 0.45))
	draw_layer.draw_line(g + Vector2(-4, -6), g + Vector2(0, -12), Color(1, 1, 1, 0.8), 2.0)

	if main.bottles.size() > 0 and not main.bottle_reward:
		var bp := Vector2(38, 134 + extra_y)
		draw_layer.draw_rect(Rect2(bp - Vector2(7, 14), Vector2(14, 28)), Color(0.1, 0.08, 0.15))
		draw_layer.draw_rect(Rect2(bp - Vector2(5, 12), Vector2(10, 24)), Color(0.45, 0.8, 0.55))
		draw_layer.draw_rect(Rect2(bp - Vector2(3, 18), Vector2(6, 6)), Color(0.7, 0.5, 0.3))
		var bt := "%d / %d" % [main.bottles.size(), main.BOTTLES_TOTAL]
		draw_layer.draw_string_outline(ThemeDB.fallback_font, bp + Vector2(22, 9), bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color(0.08, 0.12, 0.25))
		draw_layer.draw_string(ThemeDB.fallback_font, bp + Vector2(22, 9), bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	if main.has_bombs:
		var by := 134.0 + extra_y + (42.0 if main.bottles.size() > 0 and not main.bottle_reward else 0.0)
		var bc := Vector2(38, by)
		draw_layer.draw_circle(bc, 14, Color(0.1, 0.08, 0.15))
		draw_layer.draw_circle(bc, 11.5, Color(0.22, 0.25, 0.42))
		draw_layer.draw_circle(bc + Vector2(-4, -4), 3.5, Color(1, 1, 1, 0.5))
		draw_layer.draw_line(bc + Vector2(6, -10), bc + Vector2(11, -17), Color(0.85, 0.75, 0.55), 3.0)
		draw_layer.draw_circle(bc + Vector2(12, -18), 3.5, Color(1.0, 0.8, 0.3))
		var btxt := str(main.bombs)
		var bcol := Color.WHITE if main.bombs > 0 else Color(1.0, 0.5, 0.45)
		draw_layer.draw_string_outline(ThemeDB.fallback_font, bc + Vector2(22, 9), btxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color(0.08, 0.12, 0.25))
		draw_layer.draw_string(ThemeDB.fallback_font, bc + Vector2(22, 9), btxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, bcol)
	if main.state == "play" and not map_open:
		_draw_item_bar()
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
	# Wind Pearls collected.
	for i in main.PEARLS_TOTAL:
		var c := Vector2(vp.x - 40 - (main.PEARLS_TOTAL - 1 - i) * 44, 40)
		draw_layer.draw_circle(c, 17, Color(0.1, 0.08, 0.15))
		if i < main.pearls:
			draw_layer.draw_circle(c, 14, Color(0.8, 0.93, 1.0))
			draw_layer.draw_circle(c + Vector2(-4, -4), 4, Color.WHITE)
		else:
			draw_layer.draw_circle(c, 14, Color(0.3, 0.3, 0.4))
	var font := ThemeDB.fallback_font
	draw_layer.draw_string_outline(font, Vector2(vp.x - 190, 82), "WIND PEARLS", HORIZONTAL_ALIGNMENT_RIGHT, 170, 16, 6, Color(0.08, 0.12, 0.25))
	draw_layer.draw_string(font, Vector2(vp.x - 190, 82), "WIND PEARLS", HORIZONTAL_ALIGNMENT_RIGHT, 170, 16, Color.WHITE)

	# Wind compass (relative to the camera).
	var cc := Vector2(vp.x - 90, vp.y - 90)
	draw_layer.draw_circle(cc, 62, Color(0.1, 0.08, 0.15, 0.85))
	draw_layer.draw_circle(cc, 56, Color(0.95, 0.88, 0.65))
	draw_layer.draw_arc(cc, 48, 0, TAU, 48, Color(0.7, 0.55, 0.35), 2.0)
	var yaw: float = main.cam_rig.yaw
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var w: Vector3 = main.wind_dir
	var wd := Vector2(w.dot(right), -w.dot(fwd)).normalized()
	var north := Vector2(Vector3(0, 0, -1).dot(right), -Vector3(0, 0, -1).dot(fwd))
	draw_layer.draw_string(font, cc + north * 44 + Vector2(-7, 7), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.75, 0.2, 0.2))
	var tip := cc + wd * 40
	var tail := cc - wd * 32
	var side := Vector2(-wd.y, wd.x)
	draw_layer.draw_line(tail, cc + wd * 22, Color(0.2, 0.45, 0.9), 8.0)
	draw_layer.draw_colored_polygon(PackedVector2Array([tip, cc + wd * 16 + side * 14, cc + wd * 16 - side * 14]), Color(0.2, 0.45, 0.9))
	draw_layer.draw_circle(cc, 5, Color(0.1, 0.08, 0.15))
	if p.in_boat:
		var bf: Vector3 = main.boat.forward()
		var bd := Vector2(bf.dot(right), -bf.dot(fwd)).normalized()
		draw_layer.draw_line(cc, cc + bd * 30, Color(0.85, 0.3, 0.2), 3.0)
	draw_layer.draw_string_outline(font, cc + Vector2(-25, 82), "WIND", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color(0.08, 0.12, 0.25))
	draw_layer.draw_string(font, cc + Vector2(-25, 82), "WIND", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)

	if boss_name != "":
		var bw := 560.0
		var pos := Vector2((vp.x - bw) * 0.5, vp.y - 120)
		draw_layer.draw_rect(Rect2(pos - Vector2(4, 4), Vector2(bw + 8, 26)), Color(0.08, 0.06, 0.12))
		draw_layer.draw_rect(Rect2(pos, Vector2(bw, 18)), Color(0.3, 0.25, 0.35))
		draw_layer.draw_rect(Rect2(pos, Vector2(bw * boss_frac, 18)), Color(0.85, 0.2, 0.35))
		draw_layer.draw_string_outline(font, pos + Vector2(0, -10), boss_name, HORIZONTAL_ALIGNMENT_CENTER, bw, 22, 6, Color(0.08, 0.12, 0.25))
		draw_layer.draw_string(font, pos + Vector2(0, -10), boss_name, HORIZONTAL_ALIGNMENT_CENTER, bw, 22, Color.WHITE)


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
	var font := ThemeDB.fallback_font
	var x := vp.x - 180.0 - (items.size() - 1) * 62.0
	var y := vp.y - 70.0
	for it in items:
		var c := Vector2(x, y)
		var ready: bool = it[2]
		var a := 1.0 if ready else 0.4
		draw_layer.draw_circle(c, 25, Color(0.1, 0.08, 0.15, 0.85))
		draw_layer.draw_circle(c, 22, Color(0.95, 0.88, 0.68, 0.9 * a))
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
		draw_layer.draw_string_outline(font, kp, key, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color(0.08, 0.12, 0.25))
		draw_layer.draw_string(font, kp, key, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, a))
		x += 62.0
