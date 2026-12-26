class_name HUD
extends CanvasLayer
## In-game heads-up display. Most elements are drawn directly onto one Control for crispness.

const C_ORANGE := UI.ORANGE

var player: Player
var canvas: Control
var font: Font
var objective_title: Label
var objective_text: Label
var prompt_label: Label
var subtitle_panel: PanelContainer
var subtitle_label: RichTextLabel
var notify_box: VBoxContainer
var obj_panel: PanelContainer
var _ghost := 1.0             # the pale bar that trails behind lost health
var _shown_credits := 0.0
var _credit_pop := 0.0
var _weapon_t := 0.0
var _last_weapon := ""
var _boss_ghost := 1.0
var vignette: TextureRect
var _rush: ColorRect
var fade: ColorRect
var area_label: Label
var _area_tween: Tween

var _numbers: Array = []     # [world_pos, text, color, age]
var _hurt_flash := 0.0
var _subtitle_t := 0.0
var _hitmarker := 0.0
var _hitmarker_kill := 0.0
var _hit_kind := "hit"
## A level can show a countdown (timed runs) here; empty hides it.
var timer_text := ""
var timer_color := Color(1.0, 0.85, 0.3)

const SMALL := 0.82          # everything drawn on the glass, against the size it was first drawn at

## Where a place in the world falls on the (scaled) glass.
func _spot(cam: Camera3D, p: Vector3) -> Vector2:
	if absf((cam.global_transform.affine_inverse() * p).z) < 0.01:
		return Vector2(-9999, -9999)      # level with the lens, which has no place on the glass at all
	return cam.unproject_position(p) / SMALL

func _ready() -> void:
	add_to_group("hud")
	layer = 5
	UI.setup()
	font = UI.bold_font
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	canvas.draw.connect(_draw_hud)
	add_child(Coach.new())

	vignette = TextureRect.new()
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var grad := Gradient.new()
	grad.set_color(0, Color(0.8, 0.05, 0.0, 0.0))
	grad.set_color(1, Color(0.7, 0.04, 0.0, 0.62))
	grad.add_point(0.74, Color(0.8, 0.05, 0.0, 0.0))
	g.gradient = grad
	vignette.texture = g
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.modulate.a = 0.0
	add_child(vignette)
	move_child(vignette, 0)
	_rush = ColorRect.new()
	var rm := ShaderMaterial.new()
	rm.shader = preload("res://shaders/rush.gdshader")
	_rush.material = rm
	_rush.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rush.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rush.visible = false
	add_child(_rush)
	move_child(_rush, 0)

	# Objective tracker (top right): a delivery docket
	obj_panel = PanelContainer.new()
	var ds := UI.box(UI.PANEL, 10, Vector2(18, 10))
	ds.border_color = UI.ORANGE
	ds.border_width_right = 5
	obj_panel.add_theme_stylebox_override("panel", ds)
	obj_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	obj_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	obj_panel.position = Vector2(-28, 24)
	obj_panel.custom_minimum_size = Vector2(310, 0)
	obj_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(obj_panel)
	var obj := VBoxContainer.new()
	obj.add_theme_constant_override("separation", 1)
	obj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_panel.add_child(obj)
	objective_title = _label(18, UI.ORANGE)
	objective_title.add_theme_font_override("font", UI.title_font)
	obj.add_child(objective_title)
	objective_text = _label(16, UI.CREAM)
	objective_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_text.custom_minimum_size = Vector2(276, 0)
	obj.add_child(objective_text)

	# Interaction prompt
	prompt_label = _label(23, Color.WHITE)
	prompt_label.visible = false
	add_child(prompt_label)

	# Subtitles (Pip barks, radio)
	subtitle_panel = PanelContainer.new()
	var sb := UI.box(UI.PANEL, 14, Vector2(22, 10))
	subtitle_panel.add_theme_stylebox_override("panel", sb)
	subtitle_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle_panel.custom_minimum_size = Vector2(760, 0)
	subtitle_panel.position = Vector2(-380, -210)
	subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(subtitle_panel)
	subtitle_label = RichTextLabel.new()
	subtitle_label.bbcode_enabled = true
	subtitle_label.fit_content = true
	subtitle_label.scroll_active = false
	subtitle_label.add_theme_font_size_override("normal_font_size", 20)
	subtitle_label.add_theme_font_size_override("bold_font_size", 20)
	subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle_panel.add_child(subtitle_label)
	subtitle_panel.visible = false

	# Notification feed (left)
	notify_box = VBoxContainer.new()
	notify_box.position = Vector2(28, 176)
	notify_box.custom_minimum_size = Vector2(480, 0)
	notify_box.add_theme_constant_override("separation", 6)
	notify_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(notify_box)

	# Area title
	area_label = _label(54, UI.CREAM)
	area_label.add_theme_font_override("font", UI.title_font)
	area_label.add_theme_constant_override("outline_size", 14)
	area_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	area_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	area_label.custom_minimum_size = Vector2(900, 0)
	area_label.position = Vector2(-450, 150)
	area_label.modulate.a = 0.0
	add_child(area_label)

	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	create_tween().tween_property(fade, "color:a", 0.0, 1.2)

	var label := Delivered.new()
	label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	label.position = Vector2(-Delivered.SIZE.x * 0.5, 92)
	add_child(label)
	move_child(label, fade.get_index())
	Game.mission_done.connect(func(title: String, reward: Dictionary) -> void:
		hide_area()
		label.add(title, reward))
	Game.notify.connect(show_notification)
	Game.subtitle.connect(show_subtitle)
	Game.quest_updated.connect(func(_id): _refresh_objective())
	_refresh_objective()

func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _refresh_objective() -> void:
	if Game.job_title != "":
		obj_panel.visible = true
		objective_title.text = Game.job_title.to_upper()
		if objective_text.text != Game.job_text:
			objective_text.text = Game.job_text
		return
	var q := Game.tracked_quest
	if q == "" or not Game.is_quest_active(q):
		objective_title.text = ""
		objective_text.text = ""
		obj_panel.visible = false
		return
	obj_panel.visible = true
	objective_title.text = Game.quest_def(q)["title"].to_upper()
	var fresh := Game.objective_text(q)
	if fresh != objective_text.text:
		objective_text.text = fresh
		obj_panel.modulate = Color(1.7, 1.5, 1.2)
		create_tween().tween_property(obj_panel, "modulate", Color.WHITE, 0.6)

func show_notification(text: String, color: Color) -> void:
	var card := PanelContainer.new()
	var st := UI.box(UI.PANEL, 8, Vector2(14, 6))
	st.border_color = color
	st.border_width_left = 5
	card.add_theme_stylebox_override("panel", st)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _label(18, color.lerp(UI.CREAM, 0.45))
	l.text = text
	l.add_theme_constant_override("outline_size", 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(440, 0)
	card.add_child(l)
	notify_box.add_child(card)
	if notify_box.get_child_count() > 5:
		notify_box.get_child(0).queue_free()
	card.modulate.a = 0.0
	card.scale = Vector2(0.7, 1.0)
	var t := card.create_tween()
	t.tween_property(card, "modulate:a", 1.0, 0.15)
	t.parallel().tween_property(card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(5.0)
	t.tween_property(card, "modulate:a", 0.0, 0.6)
	t.tween_callback(card.queue_free)

func show_subtitle(speaker: String, text: String) -> void:
	var col := "#5ff2ff" if speaker == "Pip" else "#ffb060"
	subtitle_label.text = "[b][color=%s]%s:[/color][/b]  %s" % [col, speaker, text]
	subtitle_panel.visible = true
	_subtitle_t = 2.5 + text.length() * 0.055
	if speaker == "Pip":
		Sfx.play("pip_chirp", -8.0)

## The title goes at once: whatever it says has just been said better.
func hide_area() -> void:
	if _area_tween:
		_area_tween.kill()
	area_label.modulate.a = 0.0

func show_area(title: String) -> void:
	Sfx.sting("area")
	area_label.text = title
	area_label.pivot_offset = Vector2(450, 40)
	area_label.scale = Vector2.ONE * 0.86
	create_tween().tween_property(area_label, "scale", Vector2.ONE, 4.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	if _area_tween:
		_area_tween.kill()
	var t := create_tween()
	_area_tween = t
	t.tween_property(area_label, "modulate:a", 1.0, 0.5)
	t.tween_interval(2.5)
	t.tween_property(area_label, "modulate:a", 0.0, 1.2)

func fade_to(alpha: float, time := 0.6) -> Tween:
	var t := create_tween()
	t.tween_property(fade, "color:a", alpha, time)
	return t

func damage_number(pos: Vector3, amount: float, crit: bool) -> void:
	_numbers.append([pos + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), str(int(round(amount))) + ("!" if crit else ""),
		Color(1.0, 0.85, 0.3) if crit else Color(1, 1, 1), 0.0])
	_hitmarker = 0.15
	if amount <= 0.0:
		_numbers.pop_back()
		_hit_kind = "block"
	elif _hitmarker_kill <= 0.0:
		_hit_kind = "crit" if crit else "hit"

func on_kill(big: bool) -> void:
	_hitmarker_kill = 0.3
	Sfx.play("tell_target", -10.0 if not big else -6.0, 1.3 if not big else 1.0)

func on_player_hurt(_amount: float) -> void:
	_hurt_flash = 0.5

func _process(delta: float) -> void:
	var runner := get_tree().get_first_node_in_group("player") as Player
	var haste := runner.rush if runner else 0.0
	_rush.visible = haste > 0.02
	if _rush.visible:
		(_rush.material as ShaderMaterial).set_shader_parameter("amount", haste)
	if _subtitle_t > 0.0:
		_subtitle_t -= delta
		if _subtitle_t <= 0.0:
			subtitle_panel.visible = false
	_hurt_flash = max(0.0, _hurt_flash - delta)
	_hitmarker = max(0.0, _hitmarker - delta)
	_hitmarker_kill -= delta
	var low := 0.0
	if Game.health < Game.max_health * 0.3:
		low = 0.35 + sin(Time.get_ticks_msec() * 0.006) * 0.15
	vignette.modulate.a = max(_hurt_flash, low)
	for n in _numbers:
		n[3] += delta
	_numbers = _numbers.filter(func(n): return n[3] < 0.9)
	if player and player.focus != null and player.controls_enabled:
		prompt_label.text = player.focus.prompt
	else:
		prompt_label.text = ""
	if Game.job_title != "":
		_refresh_objective()
	elif Game.tracked_quest != "":
		var txt := Game.objective_text(Game.tracked_quest)
		if txt != objective_text.text and Game.is_quest_active(Game.tracked_quest):
			_refresh_objective()
	var hf := Game.health / Game.max_health
	_ghost = maxf(hf, _ghost - delta * (0.0 if _hurt_flash > 0.25 else 0.45))
	if absf(_shown_credits - Game.credits) > 0.5:
		if Game.credits > _shown_credits:
			_credit_pop = 1.0
		_shown_credits = move_toward(_shown_credits, Game.credits, maxf(absf(Game.credits - _shown_credits) * 6.0, 20.0) * delta)
	_credit_pop = maxf(0.0, _credit_pop - delta * 4.0)
	if player and player.current_weapon != _last_weapon:
		_last_weapon = player.current_weapon
		_weapon_t = 1.0
	_weapon_t = maxf(0.0, _weapon_t - delta * 3.5)
	canvas.queue_redraw()

# ------------------------------------------------------------------ drawing
func _draw_hud() -> void:
	if player == null or not player.controls_enabled:
		_draw_numbers()
		return
	var size := canvas.size / SMALL
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * SMALL)
	_draw_stats()
	_draw_weapon(size)
	_draw_compass(size)
	_draw_waypoint(size)
	_draw_enemy_bars()
	_draw_boss(size)
	if timer_text != "":
		var row := 0
		for line in timer_text.split("\n"):
			_text(Vector2(0, 150 + row * 34), line, 34 if row == 0 else 24, timer_color, HORIZONTAL_ALIGNMENT_CENTER, size.x)
			row += 1
	_draw_numbers()
	_draw_crosshair(size)
	_draw_prompt(size)
	_draw_tether_target()
	_draw_uplink_target()
	_draw_postmark()

func _draw_uplink_target() -> void:
	## An orange bracket round whatever Pip's Uplink would hack, and Pip's progress while he works.
	if player == null or not Game.flags.has("uplink"):
		return
	var cam := player.camera
	var pip := get_tree().get_first_node_in_group("pip")
	var busy: bool = pip != null and pip.call("is_hacking")
	var col := Color(1.0, 0.62, 0.25, 0.95)
	if busy:
		var h: Node3D = pip.get("hacking")
		var hp3: Vector3 = player.uplink_point(h)
		if not cam.is_position_behind(hp3):
			var hs := _spot(cam, hp3)
			_bar(Rect2(hs + Vector2(-40, 30), Vector2(80, 7)), float(pip.call("hack_progress")), col)
			_text(hs + Vector2(-60, 54), "HACKING", 13, col, HORIZONTAL_ALIGNMENT_CENTER, 120)
		return
	var t: Node3D = player.uplink_target
	if t == null or not is_instance_valid(t):
		return
	var pos: Vector3 = player.uplink_point(t)
	if cam.is_position_behind(pos):
		return
	var sp := _spot(cam, pos)
	var s := 20.0 + sin(Time.get_ticks_msec() * 0.01) * 2.0
	for k in 4:
		var cx := -1.0 if k % 2 == 0 else 1.0
		var cy := -1.0 if k < 2 else 1.0
		var c := sp + Vector2(cx, cy) * s
		canvas.draw_line(c, c - Vector2(cx * 9.0, 0), col, 2.5)
		canvas.draw_line(c, c - Vector2(0, cy * 9.0), col, 2.5)
	var label := UI.key("uplink") + ("  JAM" if t.is_in_group("enemy") else "  HACK")
	_text(sp + Vector2(-50, -30), label, 14, col, HORIZONTAL_ALIGNMENT_CENTER, 100)

func _draw_postmark() -> void:
	## Where the postmark is, how long it has left, and the key that snaps Jax back to it.
	if player == null or player.postmark == null or not is_instance_valid(player.postmark):
		return
	var cam := player.camera
	var pos: Vector3 = player.postmark.global_position + Vector3.UP * 1.6
	if cam.is_position_behind(pos):
		return
	var far := player.global_position.distance_to(player.postmark.global_position)
	if far < 2.0:
		return
	var sp := _spot(cam, pos)
	var col := Color(1.0, 0.55, 0.4)
	_icon("stamp", Rect2(sp - Vector2(15, 15), Vector2(30, 30)), col)
	canvas.draw_arc(sp, 23.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(player.postmark_t / player.postmark_time(), 0.0, 1.0), 32,
		col if player.postmark_t > 8.0 else UI.RED, 3.0)
	_text(sp + Vector2(-60, 44), UI.key("postmark") + "  RECALL", 14, col, HORIZONTAL_ALIGNMENT_CENTER, 120)

func _draw_tether_target() -> void:
	## A teal ring round whatever the Lumen Tether would grab right now.
	if player == null or not Game.flags.has("tether"):
		return
	var t: Node3D = player.tether_target
	if t == null or not is_instance_valid(t):
		return
	var cam := player.camera
	var pos: Vector3 = player._tether_point(t)
	if cam.is_position_behind(pos):
		return
	var sp := _spot(cam, pos)
	var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.012) * 0.12
	var col := Color(0.5, 1.0, 0.85, 0.95)
	canvas.draw_arc(sp, 18.0 * pulse, 0, TAU, 32, col, 2.5)
	for k in 4:
		var a := k * PI * 0.5 + Time.get_ticks_msec() * 0.002
		var d := Vector2(cos(a), sin(a))
		canvas.draw_line(sp + d * 22.0 * pulse, sp + d * 30.0 * pulse, col, 2.5)
	var label := UI.key("tether") + ("  PULL" if (t.is_in_group("tether_pull") or t.is_in_group("enemy")) else "  TETHER")
	_text(sp + Vector2(-50, 48), label, 14, col, HORIZONTAL_ALIGNMENT_CENTER, 100)

func _text(pos: Vector2, text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	canvas.draw_string_outline(font, pos, text, align, width, size, 5, Color(0, 0, 0, 0.8))
	canvas.draw_string(font, pos, text, align, width, size, color)

func _bar(rect: Rect2, frac: float, color: Color, back := Color(0, 0, 0, 0.55), ghost := -1.0) -> void:
	var r := rect.size.y * 0.5
	_pill(rect.grow(3), Color(0.02, 0.04, 0.07, 0.85))
	_pill(rect, back)
	if ghost > frac:
		_pill(Rect2(rect.position, Vector2(maxf(rect.size.y, rect.size.x * clampf(ghost, 0.0, 1.0)), rect.size.y)), Color(1.0, 0.9, 0.8, 0.75))
	if frac > 0.001:
		var w := maxf(r * 2.0, rect.size.x * clampf(frac, 0.0, 1.0))
		_pill(Rect2(rect.position, Vector2(w, rect.size.y)), color)
		if rect.size.y > 8.0:
			_pill(Rect2(rect.position + Vector2(r * 0.6, rect.size.y * 0.16), Vector2(maxf(w - r * 1.2, 1.0), rect.size.y * 0.24)), Color(1, 1, 1, 0.28))

var _boxes := {}

func _pill(rect: Rect2, color: Color, radius := -1) -> void:
	var k := "%s|%d" % [color.to_html(), radius if radius >= 0 else int(rect.size.y)]
	if not _boxes.has(k):
		if _boxes.size() > 150:
			_boxes.clear()
		_boxes[k] = UI.box(color, radius if radius >= 0 else int(ceil(rect.size.y * 0.5)))
	canvas.draw_style_box(_boxes[k], rect)

func _icon(name: String, rect: Rect2, color := Color.WHITE) -> void:
	canvas.draw_texture_rect(UI.icon(name), rect, false, color)

## A little key cap with what to press on it.
func _keycap(pos: Vector2, text: String, size := 20) -> float:
	var w := maxf(size * 1.7, UI.bold_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + size)
	_pill(Rect2(pos + Vector2(0, 3), Vector2(w, size * 1.6)), Color(0.55, 0.5, 0.42), 7)
	_pill(Rect2(pos, Vector2(w, size * 1.6)), UI.CREAM, 7)
	canvas.draw_string(font, pos + Vector2(0, size * 1.17), text, HORIZONTAL_ALIGNMENT_CENTER, w, size, UI.NAVY)
	return w

func _draw_prompt(size: Vector2) -> void:
	if prompt_label.text == "":
		return
	var tw := font.get_string_size(prompt_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var x := size.x * 0.5 - (tw + 70.0) * 0.5
	var y := size.y * 0.5 + 96.0
	_pill(Rect2(x - 8, y - 6, tw + 86, 46), UI.PANEL, 12)
	var w := _keycap(Vector2(x, y), UI.key("interact"))
	canvas.draw_string(font, Vector2(x + w + 12, y + 25), prompt_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)

func _draw_stats() -> void:
	var x := 28.0
	var y := 24.0
	_pill(Rect2(x, y, 412, 98), UI.PANEL, 14)
	# Level stamp, ringed by experience
	var c := Vector2(x + 48, y + 49)
	canvas.draw_circle(c, 35, UI.ORANGE)
	canvas.draw_circle(c, 29, UI.NAVY)
	canvas.draw_arc(c, 36, -PI * 0.5, -PI * 0.5 + TAU * float(Game.xp) / Game.xp_for_next(), 48, UI.CYAN, 5, true)
	canvas.draw_string(font, c + Vector2(-30, -10), "LEVEL", HORIZONTAL_ALIGNMENT_CENTER, 60, 12, UI.MUTED)
	canvas.draw_string(UI.title_font, c + Vector2(-30, 17), str(Game.level), HORIZONTAL_ALIGNMENT_CENTER, 60, 30, UI.CREAM)
	# Health
	var hf := Game.health / Game.max_health
	var hcol := UI.GREEN if hf > 0.3 else UI.RED
	_icon("heart", Rect2(x + 94, y + 13, 24, 24), hcol)
	_bar(Rect2(x + 124, y + 15, 270, 20), hf, hcol, Color(0, 0, 0, 0.55), _ghost)
	canvas.draw_string_outline(font, Vector2(x + 124, y + 32), "%d / %d" % [ceil(Game.health), Game.max_health],
		HORIZONTAL_ALIGNMENT_CENTER, 270, 16, 5, Color(0, 0, 0, 0.7))
	canvas.draw_string(font, Vector2(x + 124, y + 32), "%d / %d" % [ceil(Game.health), Game.max_health], HORIZONTAL_ALIGNMENT_CENTER, 270, 16, Color.WHITE)
	# Credits
	var s := 1.0 + _credit_pop * 0.18
	_icon("coins", Rect2(x + 94, y + 52, 26 * s, 26 * s), UI.GOLD)
	canvas.draw_string(UI.title_font, Vector2(x + 128, y + 74), str(int(round(_shown_credits))), HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * s), UI.GOLD)
	# Gadgets
	var gx := x + 372.0
	for g in [["postmark", "stamp", player.postmark != null, Color(1.0, 0.5, 0.35)],
			["glider", "parachute", player.gliding, Color(0.5, 0.9, 1.0)], ["uplink", "broadcast", player.uplink_target != null,
			Color(1.0, 0.62, 0.25)], ["tether", "link", player.tether_target != null, Color(0.5, 1.0, 0.85)]]:
		if Game.flags.has(g[0]):
			_icon(g[1], Rect2(gx, y + 53, 24, 24), g[3] if g[2] else Color(g[3], 0.35))
			gx -= 34.0
	var pip := get_tree().get_first_node_in_group("pip") as Pip
	if pip and pip.gun and Game.upgrades.get("pip_patch", 0) > 0:
		_icon("first-aid-kit", Rect2(gx, y + 53, 24, 24), Color(0.5, 1.0, 0.6, lerpf(0.2, 1.0, pip.gun.patch_ready())))

const SLOTS := ["blaster", "crossbow", "phaser", "scattergun", "arc", "seeker", "frost", "prism", "grav", "disc"]

## How full the current weapon's gauge is, its colour, and a word about it.
func _gauge(w: String) -> Array:
	var col: Color = Gear.INFO[w]["color"]
	match w:
		"blaster": return [player.heat / 100.0, UI.RED if player.overheated else col.lerp(UI.RED, player.heat / 130.0),
			"OVERHEATED" if player.overheated else "HEAT"]
		"crossbow": return [float(Game.thorns) / maxf(Game.max_thorns, 1.0), col if Game.thorns > 0 else UI.RED, "%d THORNS" % Game.thorns]
		"phaser": return [player.phaser_energy / 100.0, col, "ENERGY"]
		"scattergun": return [1.0 - clampf(player._fire_cd / 0.8, 0.0, 1.0), col, "SHELLS"]
		"arc": return [1.0 - clampf(player._fire_cd / 0.6, 0.0, 1.0), col, "CHAINS"]
		"seeker": return [1.0 - clampf(player._fire_cd / 1.1, 0.0, 1.0), col, "LOCKS ON"]
		"frost": return [1.0, col, "FREEZES SOLID"]
		"prism": return [player.prism_charge, Color.WHITE if player.prism_charge >= 0.98 else col,
			"RELEASE!" if player.prism_charge >= 0.98 else "HOLD TO CHARGE"]
		"grav": return [player.grav_ready_fraction(), col, "READY" if player.grav_ready() else "WELL ACTIVE"]
		"disc": return [1.0 if player.disc_ready() else 0.0, col, "IN HAND" if player.disc_ready() else "IN FLIGHT"]
	return [1.0, col, ""]

func _draw_weapon(size: Vector2) -> void:
	var w := player.current_weapon
	if w == "":
		return
	var r := Rect2(size.x - 408, size.y - 152, 380, 98)
	var info: Dictionary = Gear.INFO[w]
	var col: Color = info["color"]
	_pill(r, UI.PANEL, 14)
	_pill(Rect2(r.position + Vector2(8, 8), Vector2(142, 82)), Color(col, 0.16 + _weapon_t * 0.4), 10)
	var pop := 1.0 + _weapon_t * 0.25
	var iw := Vector2(134, 70) * pop
	_icon("gun_" + w, Rect2(r.position + Vector2(79, 49) - iw * 0.5, iw))
	canvas.draw_string(UI.title_font, r.position + Vector2(162, 34), Mastery.weapon_name(w).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 212, 19,
		col.lerp(Color.WHITE, 0.25))
	var lvl := Mastery.weapon_level(w)
	for k in 5:
		var at := r.position + Vector2(300 + k * 14, 80)
		canvas.draw_circle(at, 4.5, col if k < lvl else Color(1, 1, 1, 0.16))
		if k == lvl:
			canvas.draw_arc(at, 4.5, -PI * 0.5, -PI * 0.5 + TAU * Mastery.progress(w), 14, col, 2.0)
	var g := _gauge(w)
	_bar(Rect2(r.position + Vector2(164, 48), Vector2(198, 13)), g[0], g[1])
	canvas.draw_string(font, r.position + Vector2(162, 84), g[2], HORIZONTAL_ALIGNMENT_LEFT, 128, 14, UI.MUTED)
	# The rack: every gun he owns
	var owned := []
	for i in SLOTS.size():
		if Game.weapons.has(SLOTS[i]):
			owned.append(i)
	var sx := size.x - 28.0 - owned.size() * 38.0
	for i in owned:
		var id: String = SLOTS[i]
		var c: Color = Gear.INFO[id]["color"]
		var on := id == w
		_pill(Rect2(sx, size.y - 48, 34, 26), Color(c, 0.9) if on else UI.PANEL, 7)
		_icon("gun_" + id, Rect2(sx + 3, size.y - 43, 28, 16), Color.WHITE if on else Color(1, 1, 1, 0.75))
		canvas.draw_string(font, Vector2(sx, size.y - 9), str((i + 1) % 10), HORIZONTAL_ALIGNMENT_CENTER, 34, 15, c if on else UI.CREAM)
		sx += 38.0

func _draw_compass(size: Vector2) -> void:
	var cx := size.x * 0.5
	var w := 520.0
	var top := 20.0
	_pill(Rect2(cx - w * 0.5, top, w, 30), UI.PANEL)
	var yaw := player.yaw
	var dirs := {"N": 0.0, "NE": -PI * 0.25, "E": -PI * 0.5, "SE": -PI * 0.75, "S": PI, "SW": PI * 0.75, "W": PI * 0.5, "NW": PI * 0.25}
	for k in dirs:
		var rel := wrapf(dirs[k] - yaw, -PI, PI)
		if abs(rel) < 1.2:
			var x := cx - rel / 1.2 * w * 0.5
			_text(Vector2(x - 20, top + 22), k, 16 if k.length() == 1 else 12, Color(1, 1, 1, 0.95 if k.length() == 1 else 0.6),
				HORIZONTAL_ALIGNMENT_CENTER, 40)
	var target := Game.tracked_marker_node()
	if target:
		var to := target.global_position - player.global_position
		var ang := atan2(-to.x, -to.z)
		var rel2 := wrapf(ang - yaw, -PI, PI)
		var x2: float = cx - clamp(rel2 / 1.2, -1.0, 1.0) * w * 0.5
		_diamond(Vector2(x2, top + 34), 7, C_ORANGE)
	canvas.draw_line(Vector2(cx, top), Vector2(cx, top + 6), Color.WHITE, 2)

func _diamond(c: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	canvas.draw_colored_polygon(pts, color)
	pts.append(c + Vector2(0, -r))
	canvas.draw_polyline(pts, Color(0, 0, 0, 0.7), 1.5)

func _draw_waypoint(size: Vector2) -> void:
	var target := Game.tracked_marker_node()
	if target == null:
		return
	var cam := player.camera
	var pos := target.global_position + Vector3.UP * 2.6
	var dist := player.global_position.distance_to(target.global_position)
	if dist < 3.0:
		return
	var behind := cam.is_position_behind(pos)
	var sp := _spot(cam, pos)
	var margin := 60.0
	if behind:
		sp = Vector2(size.x - sp.x, size.y - margin)
	sp.x = clamp(sp.x, margin, size.x - margin)
	sp.y = clamp(sp.y, margin + 60, size.y - margin)
	var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.006) * 0.12
	_diamond(sp, 11 * pulse, C_ORANGE)
	_text(sp + Vector2(-50, 30), "%dm" % int(dist), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 100)

func _draw_enemy_bars() -> void:
	var cam := player.camera
	var now := Game.clock
	for e in get_tree().get_nodes_in_group("enemy"):
		var d: float = e.global_position.distance_to(player.global_position)
		if d > 40.0 or (now - e.last_hit > 6.0 and not e.elite) or (e.elite and d > 30.0 and now - e.last_hit > 6.0):
			continue
		var pos: Vector3 = e.global_position + Vector3.UP * (e.cfg["height"] + 0.7)
		if cam.is_position_behind(pos):
			continue
		var sp := _spot(cam, pos)
		var w := 70.0 if not e.elite else 120.0
		_bar(Rect2(sp.x - w * 0.5, sp.y, w, 7), e.hp / e.max_hp, Color(1.0, 0.35, 0.25) if not e.elite else Color(1.0, 0.6, 0.2))
		if e.elite or d < 15.0:
			_text(Vector2(sp.x - 100, sp.y - 6), e.display_name, 13 if not e.elite else 16, Color(1, 0.9, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 200)

func _draw_boss(size: Vector2) -> void:
	var bosses := get_tree().get_nodes_in_group("boss")
	if bosses.is_empty():
		return
	var b = bosses[0]
	if not b.active:
		return
	var w := 640.0
	var x := size.x * 0.5 - w * 0.5
	var y := 84.0
	var bf: float = b.hp / b.max_hp
	_boss_ghost = maxf(bf, minf(_boss_ghost, 1.0) - get_process_delta_time() * 0.12) if _boss_ghost >= bf else bf
	canvas.draw_string_outline(UI.title_font, Vector2(x, y - 9), b.display_name, HORIZONTAL_ALIGNMENT_CENTER, w, 26, 9, Color(0, 0, 0, 0.8))
	canvas.draw_string(UI.title_font, Vector2(x, y - 9), b.display_name, HORIZONTAL_ALIGNMENT_CENTER, w, 26, Color(1.0, 0.78, 0.4))
	_bar(Rect2(x, y, w, 18), bf, Color(1.0, 0.4, 0.2), Color(0, 0, 0, 0.6), _boss_ghost)
	if b.shield > 0.0:
		_bar(Rect2(x, y + 26, w, 8), b.shield / b.max_shield, Color(0.4, 0.85, 1.0))
		_text(Vector2(x, y + 54), b.shield_hint, 15, Color(0.5, 0.9, 1.0), HORIZONTAL_ALIGNMENT_CENTER, w)

func _draw_numbers() -> void:
	if player == null:
		return
	var cam := player.camera
	for n in _numbers:
		var pos: Vector3 = n[0] + Vector3.UP * n[3] * 1.2
		if cam.is_position_behind(pos):
			continue
		var sp := _spot(cam, pos)
		var col: Color = n[2]
		col.a = 1.0 - clamp((n[3] - 0.5) / 0.4, 0.0, 1.0)
		var pop := 1.0 + 0.7 * clampf(1.0 - n[3] / 0.1, 0.0, 1.0)
		_text(sp - Vector2(60, 0), n[1], int((26 if n[1].ends_with("!") else 19) * pop), col, HORIZONTAL_ALIGNMENT_CENTER, 120)

func _draw_crosshair(size: Vector2) -> void:
	var c := size * 0.5
	var w := player.current_weapon
	var col := Color(1, 1, 1, 0.9)
	if w == "":
		canvas.draw_circle(c, 2.5, col)
		return
	var gap := (8.0 if Input.is_action_pressed("aim") else 12.0) + player.bloom * 10.0
	match w:
		"crossbow":
			canvas.draw_arc(c, gap + 4, 0, TAU, 32, col, 1.5)
			canvas.draw_circle(c, 2.0, col)
		"phaser":
			canvas.draw_arc(c, gap, -0.6, 0.6, 12, col, 2)
			canvas.draw_arc(c, gap, PI - 0.6, PI + 0.6, 12, col, 2)
			canvas.draw_circle(c, 2.0, col)
		_:
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				canvas.draw_line(c + d * gap, c + d * (gap + 9), col, 2)
			canvas.draw_circle(c, 1.5, col)
	if _hitmarker_kill > 0.0:
		var ka := clampf(_hitmarker_kill / 0.2, 0.0, 1.0)
		var kr := 8.0 + (0.3 - _hitmarker_kill) * 30.0
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			canvas.draw_line(c + d * kr, c + d * (kr + 11), Color(1.0, 0.25, 0.2, ka), 3.5)
	elif _hitmarker > 0.0 and _hit_kind == "block":
		canvas.draw_arc(c, 16, PI * 0.2, PI * 0.8, 10, Color(0.7, 0.85, 1.0, _hitmarker / 0.15), 3)
	elif _hitmarker > 0.0:
		var hc := Color(1.0, 0.6 if _hit_kind == "crit" else 0.85, 0.2 if _hit_kind == "crit" else 0.4, _hitmarker / 0.15)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			canvas.draw_line(c + d * 6, c + d * 13, hc, 2)
