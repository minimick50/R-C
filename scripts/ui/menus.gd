class_name GameMenus
extends CanvasLayer
## Pause menu with settings, mission journal, world map and Dez's upgrade shop.

signal closed
signal quit_to_menu

const QuestData := preload("res://scripts/quests.gd")

var root: Control
var current := ""
var player: Player
var map_texture: ImageTexture
var _content: VBoxContainer
var _map_canvas: Control
var shop_title := "DEZ'S TRADING POST"

const SHOP := [
	{"id": "blaster", "name": "Blaster: Focused Coils", "desc": "+30% blaster damage per rank", "cost": [40, 90, 160], "max": 3},
	{"id": "crossbow", "name": "Thornbow: Tension Limbs", "desc": "+30% bolt damage. Rank 2: explosive bolt tips", "cost": [50, 120], "max": 2},
	{"id": "phaser", "name": "Phaser: Beam Lens", "desc": "+30% phaser damage per rank", "cost": [70, 140], "max": 2},
	{"id": "scattergun", "name": "Scattergun: Choke Rails", "desc": "+30% scattergun damage per rank", "cost": [80, 150, 220], "max": 3},
	{"id": "arc", "name": "Arc Caster: Capacitor Bank", "desc": "+30% arc damage per rank", "cost": [100, 180, 260], "max": 3},
	{"id": "seeker", "name": "Seeker Swarm: Hot Warheads", "desc": "+30% rocket damage per rank", "cost": [120, 210, 300], "max": 3},
	{"id": "frost", "name": "Frost Lance: Deep Chill", "desc": "+30% frost damage per rank (freezes faster)", "cost": [130, 220, 320], "max": 3},
	{"id": "prism", "name": "Prism Cannon: Focus Lattice", "desc": "+30% beam damage per rank, charges faster", "cost": [150, 240, 340], "max": 3},
	{"id": "grav", "name": "Grav Sling: Deep Well", "desc": "+30% well damage per rank, wider and longer wells", "cost": [170, 260, 360], "max": 3},
	{"id": "disc", "name": "Ricochet Disc: Lantern Edge", "desc": "+30% disc damage and one more bounce per rank", "cost": [180, 270, 380], "max": 3},
	{"id": "tether", "name": "Lumen Tether: Long Reach", "desc": "+6 m tether reach and +1 s hang time per rank", "cost": [200, 300, 420], "max": 3},
	{"id": "uplink", "name": "Pip Uplink: Overclock", "desc": "Pip hacks 30% faster, reaches 5 m further and jams robots 1 s longer per rank", "cost": [220, 320, 440], "max": 3},
	{"id": "glider", "name": "Gust Glider: Wide Wings", "desc": "Glide faster and sink slower per rank", "cost": [240, 340, 460], "max": 3},
	{"id": "wrench", "name": "Wrench: Impact Core", "desc": "+35% melee damage per rank", "cost": [35, 80, 140], "max": 3},
	{"id": "armor", "name": "Courier Jacket Plating", "desc": "Take 12% less damage per rank", "cost": [60, 130], "max": 2},
	{"id": "quiver", "name": "Bigger Quiver", "desc": "+6 maximum bolts", "cost": [30, 60], "max": 2},
	{"id": "refill", "name": "Bolt Bundle", "desc": "Refill crossbow bolts", "cost": [10], "max": 99},
	{"id": "medkit", "name": "Field Medkit", "desc": "Restore full health", "cost": [15], "max": 99},
]

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	visible = false

func is_open() -> bool:
	return visible

func open(kind: String) -> void:
	current = kind
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.play("ui", -4.0)
	_rebuild()

func close() -> void:
	if not visible:
		return
	visible = false
	current = ""
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.play("ui", -6.0, 0.8)
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or (event.is_action_pressed("journal") and current == "journal") or (event.is_action_pressed("map") and current == "map"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("journal") and current != "journal" and current != "shop":
		get_viewport().set_input_as_handled()
		open("journal")
	elif event.is_action_pressed("map") and current != "map" and current != "shop":
		get_viewport().set_input_as_handled()
		open("map")

func _rebuild() -> void:
	for c in root.get_children():
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.02, 0.04, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.09, 0.12, 0.96)
	sb.border_color = Color(1.0, 0.6, 0.2, 0.8)
	sb.border_width_left = 3
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 28
	sb.content_margin_bottom = 28
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	var w := 1100.0 if current in ["journal", "map", "shop"] else 560.0
	var h := 760.0 if current in ["journal", "map", "shop"] else 600.0
	panel.custom_minimum_size = Vector2(w, h)
	panel.position = Vector2(-w * 0.5, -h * 0.5)
	root.add_child(panel)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 12)
	panel.add_child(_content)
	match current:
		"pause": _build_pause()
		"settings": _build_settings()
		"journal": _build_journal()
		"map": _build_map()
		"shop": _build_shop()

func _title(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", Color(1.0, 0.65, 0.25))
	_content.add_child(l)

func _text(text: String, size := 18, color := Color(0.9, 0.93, 0.95), parent: Control = null) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	(parent if parent else _content).add_child(l)
	return l

func _button(text: String, cb: Callable, parent: Control = null) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 52)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(func():
		Sfx.play("ui", -4.0)
		cb.call())
	(parent if parent else _content).add_child(b)
	return b

# ------------------------------------------------------------------ pause
func _build_pause() -> void:
	_title("PAUSED")
	_text("Level %d   |   %d credits   |   Played %s" % [Game.level, Game.credits, _time(Game.play_time)], 18, Color(0.7, 0.85, 0.9))
	var first := _button("Resume", close)
	_button("Mission Journal", func(): open("journal"))
	_button("Map", func(): open("map"))
	_button("Settings", func(): open("settings"))
	_button("Save Game", func():
		if player:
			Game.player_position = player.global_position
			Game.has_position = true
		Game.notify.emit("Game saved." if Game.save_game() else "Save failed.", Color(0.6, 1.0, 0.7)))
	_button("Save and Quit to Title", func():
		if player:
			Game.player_position = player.global_position
			Game.has_position = true
		Game.save_game()
		quit_to_menu.emit())
	first.call_deferred("grab_focus")

func _time(t: float) -> String:
	return "%d:%02d" % [int(t / 60.0), int(t) % 60]

# ------------------------------------------------------------------ settings
func _build_settings() -> void:
	_title("SETTINGS")
	build_settings_controls(_content)
	_button("Back", func():
		Game.save_settings()
		open("pause"))

static func build_settings_controls(parent: Control) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 14)
	parent.add_child(grid)
	var add_slider := func(label: String, minv: float, maxv: float, value: float, cb: Callable):
		var l := Label.new()
		l.text = label
		l.add_theme_font_size_override("font_size", 20)
		grid.add_child(l)
		var s := HSlider.new()
		s.min_value = minv
		s.max_value = maxv
		s.step = 0.05
		s.value = value
		s.custom_minimum_size = Vector2(260, 30)
		s.value_changed.connect(cb)
		grid.add_child(s)
	add_slider.call("Mouse sensitivity", 0.2, 3.0, Game.mouse_sensitivity, func(v):
		Game.mouse_sensitivity = v)
	add_slider.call("Volume", 0.0, 1.0, Game.master_volume, func(v):
		Game.master_volume = v
		Game.apply_settings())
	add_slider.call("Field of view", 60.0, 100.0, Game.fov, func(v):
		Game.fov = v)
	var l2 := Label.new()
	l2.text = "Invert look"
	l2.add_theme_font_size_override("font_size", 20)
	grid.add_child(l2)
	var inv := CheckButton.new()
	inv.button_pressed = Game.invert_y
	inv.toggled.connect(func(v): Game.invert_y = v)
	grid.add_child(inv)
	var l3 := Label.new()
	l3.text = "Fullscreen"
	l3.add_theme_font_size_override("font_size", 20)
	grid.add_child(l3)
	var fs := CheckButton.new()
	fs.button_pressed = Game.fullscreen
	fs.toggled.connect(func(v):
		Game.fullscreen = v
		Game.apply_settings())
	grid.add_child(fs)

# ------------------------------------------------------------------ journal
func _build_journal() -> void:
	_title("MISSION JOURNAL")
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 30)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(hb)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(560, 0)
	left.add_theme_constant_override("separation", 10)
	hb.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 600)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hb.add_child(scroll)
	scroll.add_child(right)
	var any := false
	var finished := []
	for qid in Game.quests:
		if Game.quests[qid]["done"]:
			finished.append(Game.quest_def(qid)["title"])
	for done in [false]:
		for qid in Game.quests:
			if Game.quests[qid]["done"] != done:
				continue
			any = true
			var def := Game.quest_def(qid)
			var col := Color(1.0, 0.75, 0.35) if not done else Color(0.5, 0.6, 0.6)
			var tracked: bool = qid == Game.tracked_quest
			var t := _text(("> " if tracked else "") + def["title"] + ("   (complete)" if done else ""), 22, col, left)
			if not done:
				_text(def["summary"], 15, Color(0.75, 0.82, 0.86), left)
				_text("Objective: " + Game.objective_text(qid), 17, Color(0.5, 0.95, 1.0), left)
				if not tracked:
					var b := Button.new()
					b.text = "Track this mission"
					b.add_theme_font_size_override("font_size", 15)
					b.pressed.connect(func():
						Game.tracked_quest = qid
						Game.quest_updated.emit(qid)
						_rebuild())
					left.add_child(b)
	if not finished.is_empty():
		any = true
		_text("COMPLETED", 18, Color(0.5, 0.6, 0.6), left)
		var done_label := _text(", ".join(finished), 14, Color(0.55, 0.62, 0.65), left)
		done_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not any:
		_text("No missions yet.", 18, Color(0.7, 0.7, 0.7), left)
	_text("RECORDS", 22, Color(1.0, 0.75, 0.35), right)
	var found := 0
	for pid in QuestData.DATAPADS:
		if Game.collected.has(pid):
			found += 1
			var pad: Array = QuestData.DATAPADS[pid]
			_text(pad[0], 17, Color(0.5, 0.95, 1.0), right)
			_text(pad[1], 14, Color(0.8, 0.85, 0.88), right)
	if found == 0:
		_text("Datapads you find will appear here.", 15, Color(0.6, 0.65, 0.7), right)
	_text("\nLevel %d  |  XP %d/%d  |  Robots defeated: %d" % [Game.level, Game.xp, Game.xp_for_next(), Game.enemies_defeated], 15, Color(0.7, 0.8, 0.85), right)
	_text("J / Esc to close", 14, Color(0.5, 0.6, 0.65))

# ------------------------------------------------------------------ map
func _build_map() -> void:
	_title(_map_info()["title"])
	if map_texture == null:
		map_texture = _make_map_image()
	_map_canvas = Control.new()
	_map_canvas.custom_minimum_size = Vector2(1028, 620)
	_map_canvas.draw.connect(_draw_map)
	_content.add_child(_map_canvas)
	_text("Orange diamond: tracked objective   |   Arrow: you   |   M / Esc to close", 14, Color(0.6, 0.7, 0.75))

func _map_info() -> Dictionary:
	var w := get_parent()
	if w and w.has_method("map_info"):
		return w.map_info()
	return {
		"title": "VERDANCE  -  SURVEY MAP", "half": Terrain.HALF_SIZE,
		"places": [["Landing site", Terrain.SHIP], ["Mossgate", Terrain.TOWN], ["Varn's camp", Terrain.CAMP], ["Sunken Observatory", Terrain.RUINS], ["East grove", Terrain.GROVE], ["Western gully", Terrain.GULLY]],
	}

func _make_map_image() -> ImageTexture:
	var w := get_parent()
	if w and w.has_method("map_color"):
		var info := _map_info()
		var half: float = info["half"]
		var size := 200
		var im := Image.create(size, size, false, Image.FORMAT_RGB8)
		for y in size:
			for x in size:
				im.set_pixel(x, y, w.map_color(-half + (x + 0.5) * half * 2.0 / size, -half + (y + 0.5) * half * 2.0 / size))
		return ImageTexture.create_from_image(im)
	var n := 200
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			var wx := -Terrain.HALF_SIZE + (x + 0.5) * Terrain.HALF_SIZE * 2.0 / n
			var wz := -Terrain.HALF_SIZE + (y + 0.5) * Terrain.HALF_SIZE * 2.0 / n
			var h := Terrain.height_at(wx, wz)
			var c: Color
			if h < Terrain.WATER_LEVEL:
				c = Color(0.15, 0.45, 0.55)
			else:
				var pd := Terrain.path_distance(Vector2(wx, wz))
				c = Terrain.ground_color(wx, wz, h, pd)
				c = c.lightened(clamp(h / 30.0, 0.0, 0.5))
				if pd < 2.5:
					c = Color(0.75, 0.6, 0.4)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func _draw_map() -> void:
	var size := _map_canvas.size
	var side: float = min(size.x, size.y)
	var origin := Vector2((size.x - side) * 0.5, 0)
	_map_canvas.draw_texture_rect(map_texture, Rect2(origin, Vector2(side, side)), false)
	var info := _map_info()
	var half: float = info["half"]
	var to_map := func(p: Vector3) -> Vector2:
		return origin + Vector2((p.x + half) / (half * 2.0), (p.z + half) / (half * 2.0)) * side
	var font := ThemeDB.fallback_font
	var places: Array = info["places"]
	for pl in places:
		var mp: Vector2 = to_map.call(Vector3(pl[1].x, 0, pl[1].y))
		_map_canvas.draw_circle(mp, 4, Color(1, 1, 1, 0.8))
		_map_canvas.draw_string_outline(font, mp + Vector2(8, 5), pl[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.8))
		_map_canvas.draw_string(font, mp + Vector2(8, 5), pl[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1))
	var target := Game.tracked_marker_node()
	if target:
		var tp: Vector2 = to_map.call(target.global_position)
		var r := 9.0
		_map_canvas.draw_colored_polygon(PackedVector2Array([tp + Vector2(0, -r), tp + Vector2(r, 0), tp + Vector2(0, r), tp + Vector2(-r, 0)]), Color(1.0, 0.6, 0.2))
	if player:
		var pp: Vector2 = to_map.call(player.global_position)
		var fwd := Vector2(-sin(player.yaw), -cos(player.yaw))
		var right := Vector2(-fwd.y, fwd.x)
		_map_canvas.draw_colored_polygon(PackedVector2Array([pp + fwd * 12, pp - fwd * 7 + right * 7, pp - fwd * 3, pp - fwd * 7 - right * 7]), Color(0.35, 0.95, 1.0))

# ------------------------------------------------------------------ shop
func _build_shop() -> void:
	_title(shop_title)
	_text("You have %d credits." % Game.credits, 20, Color(1.0, 0.85, 0.4))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1028, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_content.add_child(scroll)
	scroll.add_child(grid)
	for item in SHOP:
		var rank := _rank(item["id"])
		var maxed: bool = rank >= item["max"]
		if item["id"] in ["phaser", "scattergun", "arc", "seeker", "frost", "prism", "grav", "disc"] and not Game.weapons.has(item["id"]):
			continue
		if item["id"] in ["crossbow", "quiver", "refill"] and not Game.weapons.has("crossbow"):
			continue
		if item["id"] == "tether" and not Game.flags.has("tether"):
			continue
		if item["id"] == "uplink" and not Game.flags.has("uplink"):
			continue
		if item["id"] == "glider" and not Game.flags.has("glider"):
			continue
		var cost: int = 0 if maxed else item["cost"][min(rank, item["cost"].size() - 1)]
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(500, 0)
		grid.add_child(box)
		var rank_text := "" if item["max"] > 10 else "   Rank %d/%d" % [rank, item["max"]]
		_text(item["name"] + rank_text, 19, Color(0.5, 0.95, 1.0), box)
		_text(item["desc"], 14, Color(0.75, 0.8, 0.85), box)
		var b := Button.new()
		b.text = "Maxed" if maxed else "Buy  -  %d credits" % cost
		b.disabled = maxed or Game.credits < cost
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func(): _buy(item, cost))
		box.add_child(b)
	_button("Leave shop", close)

func _rank(id: String) -> int:
	match id:
		"quiver": return int((Game.max_bolts - 12) / 6)
		"refill", "medkit": return 0
	return Game.upgrades.get(id, 0)

func _buy(item: Dictionary, cost: int) -> void:
	if Game.credits < cost:
		return
	Game.credits -= cost
	match item["id"]:
		"quiver":
			Game.max_bolts += 6
			Game.bolts += 6
		"refill":
			Game.bolts = Game.max_bolts
		"medkit":
			Game.health = Game.max_health
		_:
			Game.upgrades[item["id"]] = Game.upgrades.get(item["id"], 0) + 1
	Game.stats_changed.emit()
	Sfx.play("coin", 0.0)
	Sfx.play("objective", -6.0)
	_rebuild()
