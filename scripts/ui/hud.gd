class_name HUD
extends CanvasLayer
## In-game heads-up display. Most elements are drawn directly onto one Control for crispness.

const C_ACCENT := Color(0.35, 0.95, 1.0)
const C_ORANGE := Color(1.0, 0.6, 0.2)
const C_PANEL := Color(0.03, 0.07, 0.1, 0.72)

var player: Player
var canvas: Control
var font: Font
var objective_title: Label
var objective_text: Label
var prompt_label: Label
var subtitle_panel: PanelContainer
var subtitle_label: RichTextLabel
var notify_box: VBoxContainer
var vignette: TextureRect
var fade: ColorRect
var area_label: Label

var _numbers: Array = []     # [world_pos, text, color, age]
var _hurt_flash := 0.0
var _subtitle_t := 0.0
var _hitmarker := 0.0
var _hitmarker_kill := 0.0
var _hit_kind := "hit"
var _area_t := 0.0
## A level can show a countdown (timed runs) here; empty hides it.
var timer_text := ""
var timer_color := Color(1.0, 0.85, 0.3)

func _ready() -> void:
	add_to_group("hud")
	layer = 5
	font = ThemeDB.fallback_font
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	canvas.draw.connect(_draw_hud)

	vignette = TextureRect.new()
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var grad := Gradient.new()
	grad.set_color(0, Color(0.8, 0.05, 0.0, 0.0))
	grad.set_color(1, Color(0.8, 0.05, 0.0, 0.85))
	grad.add_point(0.55, Color(0.8, 0.05, 0.0, 0.0))
	g.gradient = grad
	vignette.texture = g
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.modulate.a = 0.0
	add_child(vignette)
	move_child(vignette, 0)

	# Objective tracker (top right)
	var obj := VBoxContainer.new()
	obj.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	obj.position = Vector2(-470, 26)
	obj.custom_minimum_size = Vector2(440, 0)
	obj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(obj)
	objective_title = _label(22, C_ORANGE)
	objective_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	obj.add_child(objective_title)
	objective_text = _label(19, Color(0.95, 0.97, 1.0))
	objective_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	objective_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_text.custom_minimum_size = Vector2(440, 0)
	obj.add_child(objective_text)
	var hint := _label(14, Color(0.7, 0.8, 0.85, 0.8))
	hint.text = "J  Journal     M  Map"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	obj.add_child(hint)

	# Interaction prompt
	prompt_label = _label(22, Color.WHITE)
	prompt_label.set_anchors_preset(Control.PRESET_CENTER)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.custom_minimum_size = Vector2(600, 0)
	prompt_label.position = Vector2(-300, 90)
	add_child(prompt_label)

	# Subtitles (Pip barks, radio)
	subtitle_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.05, 0.08, 0.7)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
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
	notify_box.position = Vector2(28, 190)
	notify_box.custom_minimum_size = Vector2(620, 0)
	notify_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(notify_box)

	# Area title
	area_label = _label(44, Color(1, 1, 1))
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
	var q := Game.tracked_quest
	if q == "" or not Game.is_quest_active(q):
		objective_title.text = ""
		objective_text.text = ""
		return
	objective_title.text = Game.quest_def(q)["title"].to_upper()
	objective_text.text = Game.objective_text(q)

func show_notification(text: String, color: Color) -> void:
	var l := _label(20, color)
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(620, 0)
	notify_box.add_child(l)
	if notify_box.get_child_count() > 5:
		notify_box.get_child(0).queue_free()
	var t := l.create_tween()
	l.modulate.a = 0.0
	t.tween_property(l, "modulate:a", 1.0, 0.25)
	t.tween_interval(5.0)
	t.tween_property(l, "modulate:a", 0.0, 0.8)
	t.tween_callback(l.queue_free)

func show_subtitle(speaker: String, text: String) -> void:
	var col := "#5ff2ff" if speaker == "Pip" else "#ffb060"
	subtitle_label.text = "[b][color=%s]%s:[/color][/b]  %s" % [col, speaker, text]
	subtitle_panel.visible = true
	_subtitle_t = 2.5 + text.length() * 0.055
	if speaker == "Pip":
		Sfx.play("talk", -6.0, 1.6)

func show_area(title: String) -> void:
	area_label.text = title
	var t := create_tween()
	t.tween_property(area_label, "modulate:a", 1.0, 0.8)
	t.tween_interval(2.5)
	t.tween_property(area_label, "modulate:a", 0.0, 1.2)

func fade_to(alpha: float, time := 0.6) -> Tween:
	var t := create_tween()
	t.tween_property(fade, "color:a", alpha, time)
	return t

func damage_number(pos: Vector3, amount: float, crit: bool) -> void:
	_numbers.append([pos + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), str(int(round(amount))) + ("!" if crit else ""), Color(1.0, 0.85, 0.3) if crit else Color(1, 1, 1), 0.0])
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
	_hurt_flash = 0.6

func _process(delta: float) -> void:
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
		prompt_label.text = "[E]  " + player.focus.prompt
	else:
		prompt_label.text = ""
	if Game.tracked_quest != "":
		var txt := Game.objective_text(Game.tracked_quest)
		if txt != objective_text.text and Game.is_quest_active(Game.tracked_quest):
			_refresh_objective()
	canvas.queue_redraw()

# ------------------------------------------------------------------ drawing
func _draw_hud() -> void:
	if player == null or not player.controls_enabled:
		_draw_numbers()
		return
	var size := canvas.size
	_draw_stats()
	_draw_weapon(size)
	_draw_compass(size)
	_draw_waypoint(size)
	_draw_enemy_bars()
	_draw_boss(size)
	if timer_text != "":
		_text(Vector2(0, 150), timer_text, 34, timer_color, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_draw_numbers()
	_draw_crosshair(size)
	_draw_tether_target()
	_draw_uplink_target()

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
			var hs := cam.unproject_position(hp3)
			_bar(Rect2(hs + Vector2(-40, 30), Vector2(80, 7)), float(pip.call("hack_progress")), col)
			_text(hs + Vector2(-60, 54), "HACKING", 13, col, HORIZONTAL_ALIGNMENT_CENTER, 120)
		return
	var t: Node3D = player.uplink_target
	if t == null or not is_instance_valid(t):
		return
	var pos: Vector3 = player.uplink_point(t)
	if cam.is_position_behind(pos):
		return
	var sp := cam.unproject_position(pos)
	var s := 20.0 + sin(Time.get_ticks_msec() * 0.01) * 2.0
	for k in 4:
		var cx := -1.0 if k % 2 == 0 else 1.0
		var cy := -1.0 if k < 2 else 1.0
		var c := sp + Vector2(cx, cy) * s
		canvas.draw_line(c, c - Vector2(cx * 9.0, 0), col, 2.5)
		canvas.draw_line(c, c - Vector2(0, cy * 9.0), col, 2.5)
	var label := "H  JAM" if t.is_in_group("enemy") else "H  HACK"
	_text(sp + Vector2(-50, -30), label, 14, col, HORIZONTAL_ALIGNMENT_CENTER, 100)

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
	var sp := cam.unproject_position(pos)
	var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.012) * 0.12
	var col := Color(0.5, 1.0, 0.85, 0.95)
	canvas.draw_arc(sp, 18.0 * pulse, 0, TAU, 32, col, 2.5)
	for k in 4:
		var a := k * PI * 0.5 + Time.get_ticks_msec() * 0.002
		var d := Vector2(cos(a), sin(a))
		canvas.draw_line(sp + d * 22.0 * pulse, sp + d * 30.0 * pulse, col, 2.5)
	var label := "G  PULL" if (t.is_in_group("tether_pull") or t.is_in_group("enemy")) else "G  TETHER"
	_text(sp + Vector2(-50, 48), label, 14, col, HORIZONTAL_ALIGNMENT_CENTER, 100)

func _text(pos: Vector2, text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	canvas.draw_string_outline(font, pos, text, align, width, size, 5, Color(0, 0, 0, 0.8))
	canvas.draw_string(font, pos, text, align, width, size, color)

func _bar(rect: Rect2, frac: float, color: Color, back := Color(0, 0, 0, 0.55)) -> void:
	canvas.draw_rect(rect.grow(2), Color(0, 0, 0, 0.6))
	canvas.draw_rect(rect, back)
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clamp(frac, 0.0, 1.0), rect.size.y)), color)

func _draw_stats() -> void:
	var x := 30.0
	var y := 34.0
	# Level badge
	canvas.draw_circle(Vector2(x + 26, y + 26), 28, Color(0.03, 0.07, 0.1, 0.85))
	canvas.draw_arc(Vector2(x + 26, y + 26), 28, -PI * 0.5, -PI * 0.5 + TAU * float(Game.xp) / Game.xp_for_next(), 40, C_ACCENT, 4)
	_text(Vector2(x, y + 20), "LV", 13, Color(0.7, 0.85, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 52)
	_text(Vector2(x, y + 42), str(Game.level), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 52)
	# Health
	var hf := Game.health / Game.max_health
	var hcol := Color(0.3, 0.95, 0.5) if hf > 0.3 else Color(1.0, 0.3, 0.25)
	_text(Vector2(x + 68, y + 14), "JAX VEGA", 15, Color(1, 1, 1, 0.85))
	_bar(Rect2(x + 68, y + 22, 300, 16), hf, hcol)
	_text(Vector2(x + 74, y + 36), "%d / %d" % [ceil(Game.health), Game.max_health], 13, Color.WHITE)
	_bar(Rect2(x + 68, y + 44, 300, 5), float(Game.xp) / Game.xp_for_next(), C_ACCENT)
	# Credits
	canvas.draw_circle(Vector2(x + 76, y + 70), 7, Color(1.0, 0.78, 0.2))
	_text(Vector2(x + 90, y + 77), "%d credits" % Game.credits, 18, Color(1.0, 0.85, 0.4))

func _draw_weapon(size: Vector2) -> void:
	var r := Rect2(size.x - 600, size.y - 130, 570, 100)
	canvas.draw_rect(r, C_PANEL)
	canvas.draw_rect(Rect2(r.position, Vector2(4, r.size.y)), C_ORANGE)
	var w := player.current_weapon
	if w == "":
		_text(r.position + Vector2(18, 36), "NO WEAPON", 20, Color(0.7, 0.7, 0.7))
	else:
		var info: Dictionary = Gear.INFO[w]
		_text(r.position + Vector2(18, 30), info["name"].to_upper(), 20, info["color"])
		match w:
			"blaster":
				_bar(Rect2(r.position + Vector2(18, 40), Vector2(290, 9)), player.heat / 100.0, Color(1.0, 0.3, 0.2) if player.overheated else Color(1.0, 0.65, 0.25))
				_text(r.position + Vector2(18, 66), "OVERHEATED" if player.overheated else "HEAT", 13, Color(1, 0.4, 0.3) if player.overheated else Color(0.8, 0.85, 0.9))
			"crossbow":
				_text(r.position + Vector2(18, 62), "BOLTS  %d / %d" % [Game.bolts, Game.max_bolts], 18, Color.WHITE if Game.bolts > 0 else Color(1, 0.4, 0.3))
			"phaser":
				_bar(Rect2(r.position + Vector2(18, 40), Vector2(290, 9)), player.phaser_energy / 100.0, Color(0.4, 0.8, 1.0))
				_text(r.position + Vector2(18, 66), "ENERGY", 13, Color(0.8, 0.85, 0.9))
			"scattergun":
				_bar(Rect2(r.position + Vector2(18, 40), Vector2(290, 9)), 1.0 - clamp(player._fire_cd / 0.8, 0.0, 1.0), Color(1.0, 0.4, 0.6))
				_text(r.position + Vector2(18, 66), "PUMP", 13, Color(0.8, 0.85, 0.9))
			"arc":
				_bar(Rect2(r.position + Vector2(18, 40), Vector2(290, 9)), 1.0 - clamp(player._fire_cd / 0.6, 0.0, 1.0), Color(0.75, 0.6, 1.0))
				_text(r.position + Vector2(18, 66), "CHARGE  -  chains between enemies", 13, Color(0.8, 0.85, 0.9))
			"seeker":
				_bar(Rect2(r.position + Vector2(18, 40), Vector2(290, 9)), 1.0 - clamp(player._fire_cd / 1.1, 0.0, 1.0), Color(0.3, 1.0, 0.8))
				_text(r.position + Vector2(18, 66), "RELOAD  -  rockets lock onto targets ahead", 13, Color(0.8, 0.85, 0.9))
			"frost":
				_bar(Rect2(r.position + Vector2(18, 40), Vector2(290, 9)), 1.0, Color(0.55, 0.88, 1.0))
				_text(r.position + Vector2(18, 66), "CHILL  -  freezes enemies, cools magma", 13, Color(0.8, 0.85, 0.9))
			"prism":
				var full: bool = player.prism_charge >= 0.98
				_bar(Rect2(r.position + Vector2(18, 40), Vector2(290, 9)), player.prism_charge, Color(1.0, 1.0, 1.0) if full else Color(1.0, 0.78, 0.95))
				_text(r.position + Vector2(18, 66), "FULL CHARGE  -  release to break starglass" if full else "CHARGE  -  hold fire, release to shoot", 13, Color(1, 0.95, 0.7) if full else Color(0.8, 0.85, 0.9))
			"grav":
				var ready: bool = player.grav_ready()
				_bar(Rect2(r.position + Vector2(18, 40), Vector2(290, 9)), player.grav_ready_fraction(), Color(0.72, 0.55, 1.0) if ready else Color(0.45, 0.4, 0.6))
				_text(r.position + Vector2(18, 66), "WELL READY  -  pulls enemies in, rips Builder plates loose" if ready else "WELL ACTIVE  -  recharging", 13, Color(0.85, 0.8, 1.0) if ready else Color(0.7, 0.7, 0.75))
			"disc":
				var in_hand: bool = player.disc_ready()
				_bar(Rect2(r.position + Vector2(18, 40), Vector2(290, 9)), 1.0 if in_hand else 0.0, Color(0.5, 1.0, 0.85) if in_hand else Color(0.35, 0.5, 0.48))
				_text(r.position + Vector2(18, 66), "IN HAND  -  bounces between targets, rings Builder chimes" if in_hand else "IN FLIGHT  -  coming back", 13, Color(0.8, 1.0, 0.92) if in_hand else Color(0.7, 0.7, 0.75))
	# Slots
	var slots := ["blaster", "crossbow", "phaser", "scattergun", "arc", "seeker", "frost", "prism", "grav", "disc"]
	for i in 10:
		var sx := r.position.x + 18 + i * 46
		var sy := r.position.y + 92
		var owned := Game.weapons.has(slots[i])
		var col: Color = Gear.INFO[slots[i]]["color"] if owned else Color(0.4, 0.4, 0.4, 0.6)
		if slots[i] == w:
			canvas.draw_rect(Rect2(sx - 4, sy - 14, 44, 20), Color(col.r, col.g, col.b, 0.25))
		_text(Vector2(sx, sy), "%d %s" % [(i + 1) % 10, slots[i].substr(0, 4).to_upper()], 12, col)
	if Game.weapons.has("wrench"):
		_text(r.position + Vector2(492, 92), "F WRENCH", 12, Color(1.0, 0.85, 0.3))
	if Game.flags.has("tether"):
		var tcol := Color(0.5, 1.0, 0.85) if player.tether_target != null else Color(0.45, 0.7, 0.65)
		_text(r.position + Vector2(492, 72), "G TETHER", 12, tcol)
	if Game.flags.has("uplink"):
		var ucol := Color(1.0, 0.62, 0.25) if player.uplink_target != null else Color(0.75, 0.55, 0.4)
		_text(r.position + Vector2(492, 52), "H UPLINK", 12, ucol)
	if Game.flags.has("glider"):
		var gcol := Color(0.5, 0.9, 1.0) if player.gliding else Color(0.45, 0.6, 0.7)
		_text(r.position + Vector2(492, 32), "UPDRAFT" if player.in_updraft else "SPC GLIDE", 12, gcol)

func _draw_compass(size: Vector2) -> void:
	var cx := size.x * 0.5
	var w := 520.0
	var top := 20.0
	canvas.draw_rect(Rect2(cx - w * 0.5, top, w, 30), Color(0.03, 0.07, 0.1, 0.55))
	var yaw := player.yaw
	var dirs := {"N": 0.0, "NE": -PI * 0.25, "E": -PI * 0.5, "SE": -PI * 0.75, "S": PI, "SW": PI * 0.75, "W": PI * 0.5, "NW": PI * 0.25}
	for k in dirs:
		var rel := wrapf(dirs[k] - yaw, -PI, PI)
		if abs(rel) < 1.2:
			var x := cx - rel / 1.2 * w * 0.5
			_text(Vector2(x - 20, top + 22), k, 16 if k.length() == 1 else 12, Color(1, 1, 1, 0.95 if k.length() == 1 else 0.6), HORIZONTAL_ALIGNMENT_CENTER, 40)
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
	var sp := cam.unproject_position(pos)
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
		var sp := cam.unproject_position(pos)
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
	_text(Vector2(x, y - 8), b.display_name, 20, Color(1.0, 0.75, 0.35), HORIZONTAL_ALIGNMENT_CENTER, w)
	_bar(Rect2(x, y, w, 14), b.hp / b.max_hp, Color(1.0, 0.4, 0.2))
	if b.shield > 0.0:
		_bar(Rect2(x, y + 18, w, 8), b.shield / b.max_shield, Color(0.4, 0.85, 1.0))
		_text(Vector2(x, y + 44), b.shield_hint, 15, Color(0.5, 0.9, 1.0), HORIZONTAL_ALIGNMENT_CENTER, w)

func _draw_numbers() -> void:
	if player == null:
		return
	var cam := player.camera
	for n in _numbers:
		var pos: Vector3 = n[0] + Vector3.UP * n[3] * 1.2
		if cam.is_position_behind(pos):
			continue
		var sp := cam.unproject_position(pos)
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
