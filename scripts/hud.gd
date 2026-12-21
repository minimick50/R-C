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
	controls_label.offset_top = -200
	controls_label.offset_right = 520
	controls_label.offset_bottom = -16
	controls_label.text = "WASD move   Mouse look   Space jump\nLeft click / J  sword (3-hit combo)\nShift  roll   E  interact / board boat\nIn the boat: W sail, A/D steer, R call the wind\nEsc frees the mouse"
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
	var press := _label(30, HORIZONTAL_ALIGNMENT_CENTER)
	press.text = "Click or press Enter to set sail"
	press.name = "Press"
	title_box.add_child(press)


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
	controls_label.visible = true
	controls_label.modulate.a = 1.0
	var tw2 := create_tween()
	tw2.tween_interval(25.0)
	tw2.tween_property(controls_label, "modulate:a", 0.0, 2.0)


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
	if title_box.visible:
		var p := title_box.get_node("Press") as Label
		p.modulate.a = 0.55 + sin(Time.get_ticks_msec() * 0.004) * 0.45
	glass_shown = move_toward(glass_shown, main.glass, maxf(30.0 * delta, absf(main.glass - glass_shown) * 4.0 * delta))
	glass_label.text = str(int(round(glass_shown)))
	glass_label.visible = main.state != "title"
	draw_layer.queue_redraw()


func _heart_poly(center: Vector2, s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		var x := 16.0 * pow(sin(a), 3)
		var y := 13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a)
		pts.append(center + Vector2(x, -y) * s)
	return pts


func _draw_hud() -> void:
	if main.state == "title":
		return
	var p = main.player
	# Hearts: each heart is 2 health.
	var hearts := int(ceil(p.max_health / 2.0))
	for i in hearts:
		var c := Vector2(40 + i * 46, 40)
		var poly := _heart_poly(c, 1.2)
		var outline := _heart_poly(c, 1.45)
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
	var g := Vector2(38, 92)
	var gem := PackedVector2Array([g + Vector2(0, -16), g + Vector2(10, 0), g + Vector2(0, 16), g + Vector2(-10, 0)])
	draw_layer.draw_colored_polygon(PackedVector2Array([g + Vector2(0, -20), g + Vector2(13, 0), g + Vector2(0, 20), g + Vector2(-13, 0)]), Color(0.1, 0.08, 0.15))
	draw_layer.draw_colored_polygon(gem, Color(0.35, 0.95, 0.45))
	draw_layer.draw_line(g + Vector2(-4, -6), g + Vector2(0, -12), Color(1, 1, 1, 0.8), 2.0)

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
