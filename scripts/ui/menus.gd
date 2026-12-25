class_name GameMenus
extends CanvasLayer
## Pause menu with settings, mission journal, world map, rogues' gallery and Dez's upgrade shop.

signal closed
signal quit_to_menu

const QuestData := preload("res://scripts/quests.gd")

var root: Control
var current := ""
var player: Player
var _content: VBoxContainer
var _map_canvas: Control
var shop_title := "DEZ'S TRADING POST"

const TABS := [["pause", "PAUSED", "package"], ["journal", "JOURNAL", "book-open"], ["map", "MAP", "map-trifold"],
	["training", "TRAINING", "lightning"], ["rogues", "ROGUES", "robot"], ["pastimes", "PASTIMES", "trophy"], ["stamps", "STAMPS", "stamp"],
	["settings", "SETTINGS", "gear-six"]]

const SHOP := [
	{"id": "blaster", "name": "Blaster: Focused Coils", "desc": "+30% blaster damage per rank", "cost": [40, 90, 160], "max": 3},
	{"id": "crossbow", "name": "Thornbow: Tension Limbs", "desc": "+30% thorn damage. Rank 2: thorns with explosive tips", "cost": [50, 120], "max": 2},
	{"id": "phaser", "name": "Phaser: Beam Lens", "desc": "+30% phaser damage per rank", "cost": [70, 140], "max": 2},
	{"id": "scattergun", "name": "Scattergun: Choke Rails", "desc": "+30% scattergun damage per rank", "cost": [80, 150, 220], "max": 3},
	{"id": "arc", "name": "Arc Caster: Capacitor Bank", "desc": "+30% arc damage per rank", "cost": [100, 180, 260], "max": 3},
	{"id": "seeker", "name": "Airmail: Express Rate", "desc": "+30% dart damage per rank", "cost": [120, 210, 300], "max": 3},
	{"id": "frost", "name": "Frost Lance: Deep Chill", "desc": "+30% frost damage per rank (freezes faster)", "cost": [130, 220, 320], "max": 3},
	{"id": "prism", "name": "Prism Cannon: Focus Lattice", "desc": "+30% beam damage per rank, charges faster", "cost": [150, 240, 340], "max": 3},
	{"id": "grav", "name": "Grav Sling: Deep Well", "desc": "+30% well damage per rank, wider and longer wells", "cost": [170, 260, 360], "max": 3},
	{"id": "disc", "name": "Ricochet Disc: Lantern Edge", "desc": "+30% disc damage and one more bounce per rank", "cost": [180, 270, 380], "max": 3},
	{"id": "tether", "name": "Lumen Tether: Long Reach", "desc": "+6 m tether reach and +1 s hang time per rank", "cost": [200, 300, 420], "max": 3},
	{"id": "uplink", "name": "Pip Uplink: Overclock",
	"desc": "Pip hacks 30% faster, reaches 5 m further and jams robots 1 s longer per rank", "cost": [220, 320, 440], "max": 3},
	{"id": "pip", "name": "Pip: Bigger Peas", "desc": "Pip's blaster hits 30% harder per rank", "cost": [45, 110, 190], "max": 3},
	{"id": "pip_trigger", "name": "Pip: Itchy Trigger Finger", "desc": "Pip fires 15% sooner per rank", "cost": [60, 130, 220], "max": 3},
	{"id": "pip_patch", "name": "Pip: First Aid Pouch",
	"desc": "When you are badly hurt, Pip throws you a patch worth 25% of your health. Each further rank adds 10%", "cost": [80, 160, 260], "max": 3},
	{"id": "pip_pop", "name": "Pip: Belt of Poppers",
	"desc": "When robots crowd in, Pip throws a popper that stops them in their tracks, longer per rank", "cost": [90, 180, 280], "max": 3},
	{"id": "glider", "name": "Gust Glider: Wide Wings", "desc": "Glide faster and sink slower per rank", "cost": [240, 340, 460], "max": 3},
	{"id": "postmark", "name": "Postmark: Fresh Ink", "desc": "Postmarks last 15 s longer and land 30% harder per rank", "cost": [260, 360, 480], "max": 3},
	{"id": "ship_guns", "name": "Tuppence: Twin Cannons", "desc": "+25% cannon damage in space per rank", "cost": [150, 260, 380], "max": 3},
	{"id": "ship_shield", "name": "Tuppence: Deflector", "desc": "+35 shield in space per rank", "cost": [150, 260, 380], "max": 3},
	{"id": "ship_engine", "name": "Tuppence: Afterburners", "desc": "Flies 12% faster per rank", "cost": [130, 230, 340], "max": 3},
	{"id": "ship_missiles", "name": "Tuppence: Missile Rack", "desc": "+2 missiles, and each hits 25% harder, per rank", "cost": [170, 280, 400], "max": 3},
	{"id": "hammer", "name": "Hammer: Impact Core", "desc": "+35% melee damage per rank", "cost": [35, 80, 140], "max": 3},
	{"id": "armor", "name": "Courier Jacket Plating", "desc": "Take 12% less damage per rank", "cost": [60, 130], "max": 2},
	{"id": "quiver", "name": "Bigger Quiver", "desc": "Carry 6 more thorns", "cost": [30, 60], "max": 2},
	{"id": "refill", "name": "Bundle of Thorns", "desc": "Refill the Thornbow", "cost": [10], "max": 99},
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
		if event.is_action_pressed("training") and player and player.controls_enabled and not player.dead:
			get_viewport().set_input_as_handled()
			open("training")
		return
	var turn := 0
	if event is InputEventJoypadButton and event.pressed:
		turn = int(event.button_index == JOY_BUTTON_RIGHT_SHOULDER) - int(event.button_index == JOY_BUTTON_LEFT_SHOULDER)
	elif event is InputEventKey and event.pressed:
		turn = int(event.keycode == KEY_PAGEDOWN) - int(event.keycode == KEY_PAGEUP)
	if turn != 0 and current not in ["shop", "contracts"]:
		get_viewport().set_input_as_handled()
		if current == "settings":
			Game.save_settings()
		var here := 0
		for i in TABS.size():
			if TABS[i][0] == current:
				here = i
		open(TABS[posmod(here + turn, TABS.size())][0])
		return
	if event.is_action_pressed("training") and current == "training":
		get_viewport().set_input_as_handled()
		close()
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
	dim.color = Color(0.02, 0.05, 0.1, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var wide: bool = current in ["journal", "map", "shop", "stamps", "contracts", "training", "rogues", "pastimes"]
	var panel := PanelContainer.new()
	var sb := UI.box(Color(UI.NAVY, 0.97), 20, Vector2(38, 28))
	sb.border_color = UI.ORANGE
	sb.border_width_top = 7
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	var w := 1180.0 if wide else 880.0
	var h := 780.0 if wide else (540.0 if current == "pause" else 620.0)
	panel.custom_minimum_size = Vector2(w, h)
	panel.position = Vector2(-w * 0.5, -h * 0.5 + (22 if wide else 0))
	root.add_child(panel)
	if current not in ["shop", "contracts"]:
		_tabs(w, h, 22.0 if wide else 0.0)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 12)
	panel.add_child(_content)
	match current:
		"pause": _build_pause()
		"settings": _build_settings()
		"journal": _build_journal()
		"map": _build_map()
		"shop": _build_shop()
		"stamps": _build_stamps()
		"training": _build_training()
		"contracts": _build_contracts()
		"rogues": _build_rogues()
		"pastimes": _build_pastimes()

## Folder tabs along the top, so every page is one click away, or one press of a shoulder button.
func _tabs(w: float, h: float, drop: float) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.set_anchors_preset(Control.PRESET_CENTER)
	hb.position = Vector2(-w * 0.5 + 20, -h * 0.5 + drop - 50)
	root.add_child(hb)
	for t in TABS:
		var on: bool = t[0] == current
		var b := Button.new()
		b.text = t[1]
		b.icon = UI.icon(t[2])
		b.expand_icon = true
		b.custom_minimum_size = Vector2(minf(132.0, (w - 40.0 - 8.0 * (TABS.size() - 1)) / TABS.size()), 50)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 17 if w > 900.0 else 13)
		b.add_theme_constant_override("icon_max_width", 22 if w > 900.0 else 15)
		var st := UI.box(UI.ORANGE if on else Color(0.12, 0.18, 0.27), 12, Vector2(14 if w > 900.0 else 8, 6))
		st.corner_radius_bottom_left = 0
		st.corner_radius_bottom_right = 0
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, st)
		b.add_theme_color_override("font_color", UI.NAVY if on else UI.CREAM)
		b.add_theme_color_override("icon_normal_color", UI.NAVY if on else UI.CREAM)
		b.pressed.connect(func(): open(t[0]))
		hb.add_child(b)

func _title(text: String) -> void:
	_content.add_child(UI.label(text, 38, UI.ORANGE, UI.title_font))

func _text(text: String, size := 18, color := Color(0.9, 0.93, 0.95), parent: Control = null) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if size <= 17:
		l.add_theme_font_override("font", UI.body_font)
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
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 26)
	_content.add_child(hb)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(380, 0)
	left.add_theme_constant_override("separation", 12)
	hb.add_child(left)
	var first := _button("Resume", close, left)
	var job := Contracts.here()
	if job and job.job != "":
		_button("Give up this contract", func():
			job.stop("Contract abandoned.")
			close(), left)
	_button("Photo mode", func():
		close()
		PhotoMode.start(get_parent(), player), left)
	if player and not player.dead and "checkpoint" in player.get_parent() and not player.get_parent().get("_launching"):
		_button("Stuck?  Back to the last checkpoint", func():
			close()
			player.died.emit(), left)
	_button("Training" + ("   (%d to spend)" % Mastery.points() if Mastery.points() > 0 else ""), func(): open("training"), left)
	_button("Settings", func(): open("settings"), left)
	_button("Save Game", func():
		if player:
			Game.player_position = Indoors.spot(player)
			Game.has_position = true
		Game.notify.emit("Game saved." if Game.save_game() else "Save failed.", Color(0.6, 1.0, 0.7)), left)
	_button("Save and Quit to Title", func():
		if player:
			Game.player_position = Indoors.spot(player)
			Game.has_position = true
		Game.save_game()
		quit_to_menu.emit(), left)
	# The delivery note: where he is, what he is meant to be doing, and how it is going
	var note := _card(hb, UI.ORANGE)
	note.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Game.is_quest_active(Game.tracked_quest):
		_text(Game.quest_def(Game.tracked_quest)["title"], 26, UI.GOLD, note).add_theme_font_override("font", UI.title_font)
		_text(Game.objective_text(Game.tracked_quest), 18, UI.CYAN, note)
		_pips(note, Game.tracked_quest)
	else:
		_text("No mission", 26, UI.GOLD, note).add_theme_font_override("font", UI.title_font)
		_text("The galaxy map in the Tuppence shows where to go next.", 17, UI.CREAM, note)
	note.add_child(HSeparator.new())
	for row in _tally():
		_row(note, row[0], row[1])
	_text("%s   turn the page" % ("LB / RB" if UI.using_pad else "Page Up / Page Down"), 14, Color(0.5, 0.6, 0.65))
	first.call_deferred("grab_focus")

## How the whole journey is going, as label and value.
func _tally() -> Array:
	var pads := Game.collected.keys().filter(func(k): return (QuestData.DATAPADS.has(k) or FrontierQuests.PADS.has(k))).size()
	return [["Level", "%d   (%d / %d XP)" % [Game.level, Game.xp, Game.xp_for_next()]], ["Credits", str(Game.credits)],
		["Robots defeated", str(Game.enemies_defeated)],
		["Rogues' gallery", "%d / %d" % [Rogues.count(), Rogues.LIST.size()]], ["Stamps", "%d / %d" % [Album.count(), Album.STAMPS.size()]],
		["Records", "%d / %d" % [pads, QuestData.DATAPADS.size() + FrontierQuests.PADS.size()]],
		["Time on the road", _time(Game.play_time)]]

func _row(parent: Control, what: String, value: String) -> void:
	var hb := HBoxContainer.new()
	parent.add_child(hb)
	var a := UI.label(what, 18, UI.MUTED)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(a)
	hb.add_child(UI.label(value, 18, UI.CREAM))

## A panel with a stripe of colour down its left side; returns the column to fill.
func _card(parent: Control, stripe: Color, bg := Color(0.1, 0.15, 0.23)) -> VBoxContainer:
	var card := PanelContainer.new()
	var st := UI.box(bg, 12, Vector2(20, 14))
	st.border_width_left = 6
	st.border_color = stripe
	card.add_theme_stylebox_override("panel", st)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	card.add_child(vb)
	return vb

## One dot for each step of a mission, filled as they are done.
func _pips(parent: Control, qid: String) -> void:
	var steps: int = Game.quest_def(qid)["stages"].size()
	var at: int = Game.quests[qid]["stage"]
	parent.add_child(UI.label("\u25cf ".repeat(at) + "\u25cb ".repeat(steps - at) + "  %d of %d steps done" % [at, steps], 15, UI.MUTED))

func _time(t: float) -> String:
	return "%d:%02d" % [int(t / 60.0), int(t) % 60]

# ------------------------------------------------------------------ stamps and jackets
func _build_stamps() -> void:
	_title("STAMP ALBUM   %d / %d" % [Album.count(), Album.STAMPS.size()])
	var hint := UI.label("Point at a stamp to see how it is earned.", 18, UI.MUTED)
	var grid := GridContainer.new()
	grid.columns = 10
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 7)
	_content.add_child(grid)
	for id in Album.STAMPS:
		var s := Album.Stamp.new()
		s.id = id
		s.custom_minimum_size = Vector2(107, 118)
		s.mouse_entered.connect(func(): hint.text = "%s: %s%s" % [Album.STAMPS[id][0], Album.STAMPS[id][1], "  (earned)" if Album.has(id) else ""])
		grid.add_child(s)
	_content.add_child(hint)
	_text("JACKETS   -   courier rating %d, from contracts" % Contracts.rating(), 20, UI.GOLD)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	_content.add_child(row)
	for i in Contracts.JACKETS.size():
		var j: Array = Contracts.JACKETS[i]
		var open_: bool = Contracts.owns(j)
		var b := Button.new()
		b.custom_minimum_size = Vector2(114, 50)
		b.text = j[0] if open_ else ("Rating %d" % j[1] if int(j[1]) < 1000 else ("13 lost letters" if int(j[1]) == 1000 else "13 pastimes"))
		b.disabled = not open_
		b.add_theme_font_size_override("font_size", 15)
		var st := UI.box(j[2] if open_ else Color(0.12, 0.16, 0.23), 12, Vector2(5, 6))
		if i == Contracts.jacket():
			st.set_border_width_all(4)
			st.border_color = UI.CREAM
		for k in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(k, st)
		var ink := UI.NAVY if (j[2] as Color).get_luminance() > 0.45 else UI.CREAM
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, ink)
		b.pressed.connect(func():
			Game.flags["jacket"] = i
			Contracts.wear(player)
			Sfx.play("ui", -2.0, 1.2)
			_rebuild())
		row.add_child(b)

# ------------------------------------------------------------------ pastimes
func _build_pastimes() -> void:
	_title("PASTIMES   %d / %d" % [Pastime.wins(), Game.WORLD_ORDER.size()])
	var hint := UI.label("One on every world, and a jacket for winning them all. Point at one to see where it is.", 18, UI.MUTED)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_content.add_child(grid)
	for i in Game.WORLD_ORDER.size():
		var id: String = Game.WORLD_ORDER[i]
		var past := Landing.pastime(id)
		var been: bool = i == 0 or Game.location == id or past[1] > 0 or Game.is_quest_done(Contracts.FINALE[Game.WORLD_ORDER[i - 1]])
		var tint: Color = Album.STAMPS[id][3]
		var got: bool = past[1] == 2
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(211, 184)
		var st := UI.box(tint.darkened(0.42) if got else Color(0.1, 0.15, 0.23), 14, Vector2(16, 12))
		st.border_width_top = 6
		st.border_color = UI.GOLD if got else (tint if been else Color(0.2, 0.26, 0.34))
		card.add_theme_stylebox_override("panel", st)
		grid.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 5)
		card.add_child(vb)
		vb.add_child(UI.label(Album.STAMPS[id][0], 22, UI.CREAM if been else UI.MUTED, UI.title_font))
		if not been:
			_text("Somewhere you have not been yet", 16, UI.MUTED, vb).custom_minimum_size = Vector2(176, 0)
			continue
		var what := _text(String(past[0]).get_slice(",", 0), 16, Color(0.86, 0.9, 0.94), vb)
		what.custom_minimum_size = Vector2(176, 44)
		var best := Pastime.record(id)
		_text("Best: %s" % best if best != "" else "Not tried yet", 17, UI.GOLD if got else (UI.CREAM if best != "" else UI.MUTED),
			vb).custom_minimum_size = Vector2(176, 0)
		var room := Control.new()
		room.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(room)
		_text("Fish: %d of %d kinds" % [Fish.count(id), Fish.KINDS[id].size()], 15,
			UI.CYAN if Fish.count(id) >= Fish.KINDS[id].size() else UI.MUTED, vb).custom_minimum_size = Vector2(176, 0)
		if QuarterPlans.PLANS.has(id):
			var spare := Pastime.best(PostRound.key(id))
			_text("Post round: %s" % ("%d s to spare" % int(spare) if spare > 0.0 else "not yet"), 15, UI.CYAN if spare > 0.0 else UI.MUTED,
				vb).custom_minimum_size = Vector2(176, 0)
		var ex := Express.best(id)
		if ex > 0.0:
			_text("Express: %s%s" % [Contracts._clock(ex),
				"  (%s)" % Express.RANKS[Express.rank(id)].capitalize() if Express.rank(id) > 0 else ""], 15,
				Contracts.RANK_COLORS[Express.rank(id)], vb).custom_minimum_size = Vector2(176, 0)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_entered.connect(func(): hint.text = past[2])
	_content.add_child(hint)

# ------------------------------------------------------------------ training
func _build_training() -> void:
	_title("TRAINING   -   %d point%s to spend" % [Mastery.points(), "" if Mastery.points() == 1 else "s"])
	var hint := UI.label("Every level is worth one point. Click a skill to learn it.", 18, UI.MUTED)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	_content.add_child(cols)
	for b in 3:
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 7)
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(vb)
		var tint: Color = Mastery.BRANCHES[b][1]
		vb.add_child(UI.label(Mastery.BRANCHES[b][0], 24, tint, UI.title_font))
		for id in Mastery.SKILLS:
			var s: Array = Mastery.SKILLS[id]
			if int(s[5]) != b:
				continue
			var r := Mastery.rank(id)
			var full: bool = r >= int(s[2])
			var k := Button.new()
			k.custom_minimum_size = Vector2(350, 54)
			k.alignment = HORIZONTAL_ALIGNMENT_LEFT
			k.icon = UI.icon(s[4])
			k.expand_icon = true
			k.add_theme_constant_override("icon_max_width", 28)
			k.add_theme_font_size_override("font_size", 18)
			k.text = "  %s   %s" % [s[0], "\u25cf".repeat(r) + "\u25cb".repeat(int(s[2]) - r)]
			var st := UI.box(Color(tint, 0.34) if full else Color(tint, 0.17) if r > 0 else Color(0.1, 0.15, 0.23), 10, Vector2(14, 6))
			if Mastery.can_learn(id):
				st.set_border_width_all(2)
				st.border_color = tint
			for m in ["normal", "hover", "pressed", "focus"]:
				k.add_theme_stylebox_override(m, st)
			k.add_theme_color_override("icon_normal_color", tint if r > 0 or Mastery.can_learn(id) else Color(0.4, 0.46, 0.55))
			var about := "%s: %s  -  %s" % [s[0], s[1], "learned" if full else "%d point%s" % [s[3], "" if s[3] == 1 else "s"]]
			k.mouse_entered.connect(func(): hint.text = about)
			k.focus_entered.connect(func(): hint.text = about)
			k.pressed.connect(func():
				if Mastery.learn(id):
					Sfx.play("ui_confirm", 0.0)
					_rebuild()
				else:
					Sfx.play("ui", -4.0, 0.6))
			vb.add_child(k)
	_content.add_child(hint)
	_text("WEAPONS   -   they grow by defeating things. Level 3 teaches a trick, level 5 is an evolution.", 19, UI.GOLD)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	_content.add_child(grid)
	for id in Mastery.WEAPONS:
		var got: bool = Game.weapons.has(id) or id == "pip"
		var w: Array = Mastery.WEAPONS[id]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(174, 92)
		var lvl := Mastery.weapon_level(id)
		var st := UI.box(Color(w[4], 0.22) if got and lvl >= 5 else Color(0.1, 0.15, 0.23), 10, Vector2(12, 8))
		card.add_theme_stylebox_override("panel", st)
		# Its picture lies behind the writing: in colour once it is yours, a shadow until then
		var pic := TextureRect.new()
		pic.texture = UI.icon("gun_" + id)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.modulate = Color(1, 1, 1, 0.85) if got else Color(0.02, 0.04, 0.08, 0.75)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_END
		pic.size_flags_vertical = Control.SIZE_SHRINK_END
		pic.custom_minimum_size = Vector2(86, 50)
		card.add_child(pic)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		card.add_child(vb)
		vb.add_child(UI.label(Mastery.weapon_name(id) if got else "Not found yet", 17, w[4] if got else Color(0.4, 0.46, 0.55), UI.title_font))
		if got:
			vb.add_child(UI.label("Level %d%s" % [lvl, "  (evolved)" if lvl >= 5 else ""], 15, UI.CREAM))
			var bar := ProgressBar.new()
			bar.custom_minimum_size = Vector2(62, 9)
			bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			bar.max_value = 1.0
			bar.value = Mastery.progress(id)
			bar.show_percentage = false
			bar.add_theme_stylebox_override("background", UI.box(Color(0, 0, 0, 0.5), 4, Vector2.ZERO))
			bar.add_theme_stylebox_override("fill", UI.box(w[4], 4, Vector2.ZERO))
			vb.add_child(bar)
			var tip := "%s: level 3 - %s.  Level 5 - becomes the %s: %s." % [w[0], w[2], w[1], String(w[3]).to_lower()]
			card.mouse_entered.connect(func(): hint.text = tip)
		grid.add_child(card)
	var again := _button("Forget every skill and get the points back (free)", func():
		Mastery.unlearn_all()
		_rebuild())
	again.custom_minimum_size = Vector2(0, 40)
	again.add_theme_font_size_override("font_size", 17)
	again.disabled = Mastery.spent() == 0

# ------------------------------------------------------------------ contracts
func _build_contracts() -> void:
	var c := Contracts.here()
	_title("COURIER CONTRACTS")
	_text("Courier rating %d   |   %d gold   |   better ranks pay more, and unlock jackets" % [Contracts.rating(), Contracts.golds()], 20, UI.GOLD)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(row)
	var first: Button = null
	for id in Contracts.jobs_for(c.world):
		var job: Dictionary = Contracts.JOBS[id]
		var rank := Contracts.rank_of(c.world, id)
		var card := PanelContainer.new()
		var st := UI.box(Color(0.1, 0.15, 0.23), 16, Vector2(24, 22))
		st.border_width_top = 6
		st.border_color = Contracts.RANK_COLORS[rank]
		card.add_theme_stylebox_override("panel", st)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 14)
		card.add_child(vb)
		vb.add_child(UI.image(job["icon"], Vector2(90, 90), Contracts.RANK_COLORS[rank] if rank > 0 else UI.ORANGE))
		vb.add_child(UI.label(job["name"], 28, UI.CREAM, UI.title_font))
		var about := _text(job["about"], 17, Color(0.82, 0.87, 0.92), vb)
		about.custom_minimum_size = Vector2(260, 120)
		var best := Contracts.best_of(c.world, id)
		_text("%s   %s" % [Contracts.RANKS[rank].capitalize(), "best %s" % Contracts._clock(best)] if rank > 0 else "Not done yet", 20,
			Contracts.RANK_COLORS[rank], vb)
		var gap := Control.new()
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(gap)
		var b := _button("Start" if rank == 0 else "Go again", func():
			close()
			c.start(id), vb)
		if first == null:
			first = b
	_button("Not now", close)
	if first:
		first.call_deferred("grab_focus")

# ------------------------------------------------------------------ settings
func _build_settings() -> void:
	_title("SETTINGS")
	build_settings_controls(_content)
	_button("Back", func():
		Game.save_settings()
		open("pause"))

static func build_settings_controls(parent: Control) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 14)
	parent.add_child(grid)
	var note := func(text: String):
		var l := UI.label(text, 15, UI.MUTED)
		l.add_theme_font_override("font", UI.body_font)
		grid.add_child(l)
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
		note.call("")
	add_slider.call("Mouse sensitivity", 0.2, 3.0, Game.mouse_sensitivity, func(v):
		Game.mouse_sensitivity = v)
	add_slider.call("Master volume", 0.0, 1.0, Game.master_volume, func(v):
		Game.master_volume = v
		Game.apply_settings())
	add_slider.call("Music volume", 0.0, 1.0, Game.music_volume, func(v):
		Game.music_volume = v
		Game.apply_settings())
	add_slider.call("Sound volume", 0.0, 1.0, Game.sfx_volume, func(v):
		Game.sfx_volume = v
		Game.apply_settings())
	add_slider.call("Camera shake", 0.0, 1.0, Game.shake_scale, func(v): Game.shake_scale = v)
	add_slider.call("Field of view", 60.0, 100.0, Game.fov, func(v):
		Game.fov = v)
	grid.add_child(UI.label("Difficulty", 20))
	var db := HBoxContainer.new()
	db.add_theme_constant_override("separation", 6)
	grid.add_child(db)
	var levels := ButtonGroup.new()
	for q in 3:
		var b := Button.new()
		b.text = ["Relaxed", "Courier", "Legend"][q]
		b.tooltip_text = ["Enemies hit about half as hard", "The way it was meant to be", "Enemies hit much harder and take more beating"][q]
		b.toggle_mode = true
		b.button_group = levels
		b.button_pressed = Game.difficulty == q
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func(): Game.difficulty = q)
		db.add_child(b)
	note.call("How hard the robots hit")
	grid.add_child(UI.label("Graphics quality", 20))
	var qb := HBoxContainer.new()
	qb.add_theme_constant_override("separation", 6)
	grid.add_child(qb)
	var group := ButtonGroup.new()
	for q in 3:
		var b := Button.new()
		b.text = ["Low", "Medium", "High"][q]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = Game.quality == q
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func():
			Game.quality = q
			Game.apply_settings())
		qb.add_child(b)
	note.call("Lower it if the game is slow")
	var add_switch := func(text: String, value: bool, about: String, cb: Callable):
		grid.add_child(UI.label(text, 20))
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = value
		b.text = "On" if value else "Off"
		b.custom_minimum_size = Vector2(90, 0)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.add_theme_font_size_override("font_size", 16)
		b.toggled.connect(func(v):
			b.text = "On" if v else "Off"
			cb.call(v))
		grid.add_child(b)
		note.call(about)
	add_switch.call("Keep it smooth", Game.smooth, "Draws a slightly smaller picture when it has to", func(v):
		Game.smooth = v
		Game.apply_settings())
	add_switch.call("Invert look", Game.invert_y, "Push up to look down", func(v): Game.invert_y = v)
	add_switch.call("Fullscreen", Game.fullscreen, "", func(v):
		Game.fullscreen = v
		Game.apply_settings())

# ------------------------------------------------------------------ journal
func _build_journal() -> void:
	_title("MISSION JOURNAL")
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 26)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(hb)
	var left := _column(hb, 620)
	var right := _column(hb, 0)
	var order := Game.quests.keys().filter(func(q): return not Game.quests[q]["done"])
	order.sort_custom(func(a, b): return int(a == Game.tracked_quest) > int(b == Game.tracked_quest))
	for qid in order:
		var def := Game.quest_def(qid)
		var tracked: bool = qid == Game.tracked_quest
		var c := _card(left, UI.ORANGE if tracked else Color(0.25, 0.34, 0.46), Color(0.13, 0.19, 0.29) if tracked else Color(0.1, 0.15, 0.23))
		_text(def["title"], 24, UI.GOLD, c).add_theme_font_override("font", UI.title_font)
		_text(def["summary"], 15, Color(0.75, 0.82, 0.86), c)
		for i in int(Game.quests[qid]["stage"]):
			_text("\u2022  " + def["stages"][i]["text"], 15, Color(0.46, 0.56, 0.62), c)
		_text("\u25b6  " + Game.objective_text(qid), 18, UI.CYAN, c)
		_pips(c, qid)
		if not tracked:
			var b := _button("Track this mission", func():
				Game.tracked_quest = qid
				Game.quest_updated.emit(qid)
				_rebuild(), c)
			b.custom_minimum_size = Vector2(200, 36)
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			b.add_theme_font_size_override("font_size", 16)
	if order.is_empty():
		_text("Nothing outstanding. Enjoy it while it lasts.", 18, Color(0.7, 0.7, 0.7), left)
	var finished := Game.quests.keys().filter(func(q): return Game.quests[q]["done"])
	if not finished.is_empty():
		_text("DELIVERED   %d" % finished.size(), 20, UI.GOLD, left)
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 7)
		flow.add_theme_constant_override("v_separation", 7)
		left.add_child(flow)
		for qid in finished:
			var l := UI.label(Game.quest_def(qid)["title"], 15, Color(0.72, 0.84, 0.76))
			l.add_theme_stylebox_override("normal", UI.box(Color(0.14, 0.3, 0.24), 8, Vector2(11, 5)))
			flow.add_child(l)
	_text("SO FAR", 20, UI.GOLD, right)
	var sums := _card(right, UI.CYAN)
	for row in _tally():
		_row(sums, row[0], row[1])
	_text("RECORDS", 20, UI.GOLD, right)
	var found := 0
	for pid in QuestData.DATAPADS.keys() + FrontierQuests.PADS.keys():
		if Game.collected.has(pid):
			found += 1
			var pad: Array = QuestData.DATAPADS.get(pid, FrontierQuests.PADS.get(pid))
			var c := _card(right, Color(0.25, 0.34, 0.46))
			_text(pad[0], 17, UI.CYAN, c)
			_text(pad[1], 14, Color(0.8, 0.85, 0.88), c)
	if found == 0:
		_text("Datapads you find will appear here.", 15, Color(0.6, 0.65, 0.7), right)
	_text("%s / Esc to close" % UI.key("journal"), 14, Color(0.5, 0.6, 0.65))

## A column that scrolls when there is too much in it. A width of 0 takes what is left.
func _column(parent: Control, width: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(width, 600)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if width == 0.0:
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_right", 14)
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(room)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	room.add_child(vb)
	return vb

# ------------------------------------------------------------------ rogues' gallery
func _build_rogues() -> void:
	_title("ROGUES' GALLERY   %d / %d" % [Rogues.count(), Rogues.LIST.size()])
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 24)
	_content.add_child(hb)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	hb.add_child(grid)
	var side := _card(hb, UI.ORANGE)
	side.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(0, 320)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var frame := PanelContainer.new()
	side.add_child(frame)
	frame.add_child(pic)
	var who := UI.label("", 28, UI.GOLD, UI.title_font)
	who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(who)
	var place := UI.label("", 17, UI.MUTED)
	place.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(place)
	var about := _text("", 17, UI.CREAM, side)
	var shadow := Color(0.03, 0.055, 0.1)
	var show_ := func(id: String):
		var met := Rogues.known(id)
		pic.texture = Rogues.picture(id)
		pic.modulate = Color.WHITE if met else shadow
		# Against the light, so that the shape can be made out
		frame.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.0) if met else Color(0.21, 0.3, 0.41), 12, Vector2(8, 8)))
		who.text = Rogues.LIST[id][0] if met else "Not beaten yet"
		place.text = Rogues.home(id) + ("   \u2022   beaten %s" % ["once" if Rogues.times(id) < 2 else "%d times" % Rogues.times(id)] if met else "")
		about.text = Rogues.LIST[id][2] if met else ("Something big." if Rogues.is_boss(id) else "It is out there somewhere.")
	var last: String = Game.flags.get("beat_last", "scrapper")
	for id in Rogues.LIST:
		var met := Rogues.known(id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(106, 112)
		b.icon = Rogues.picture(id)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var tint := UI.ORANGE if Rogues.is_boss(id) else UI.CYAN
		for k in ["normal", "hover", "pressed", "focus"]:
			var st := UI.box(Color(tint, 0.16) if met else Color(0.21, 0.3, 0.41), 10, Vector2(6, 6))
			if k != "normal":
				st.set_border_width_all(3)
				st.border_color = tint
			b.add_theme_stylebox_override(k, st)
		for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
			b.add_theme_color_override(k, Color.WHITE if met else shadow)
		b.mouse_entered.connect(func(): show_.call(id))
		b.focus_entered.connect(func(): show_.call(id))
		grid.add_child(b)
		if id == last:
			b.call_deferred("grab_focus")
	show_.call(last)
	_text("Everything you have beaten, with Pip's notes. Orange cards are the big ones.", 16, UI.MUTED)

# ------------------------------------------------------------------ map
const MAP_SIDE := 620.0

func _build_map() -> void:
	_title(_map_info()["title"])
	var chart := _chart()
	_map_canvas = Control.new()
	_map_canvas.custom_minimum_size = Vector2(1028, MAP_SIDE)
	_map_canvas.draw.connect(_draw_map)
	_content.add_child(_map_canvas)
	var sheet := TextureRect.new()
	sheet.texture = chart[0]
	sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sheet.size = Vector2.ONE * MAP_SIDE
	sheet.show_behind_parent = true
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/chart.gdshader")
	m.set_shader_parameter("tint", chart[0])
	m.set_shader_parameter("relief", chart[1])
	m.set_shader_parameter("water", Terrain.water_level)
	m.set_shader_parameter("span", float(_map_info()["half"]) * 2.0)
	m.set_shader_parameter("rise", chart[2])
	sheet.material = m
	_map_canvas.add_child(sheet)
	_map_canvas.add_child(_map_notes())
	if Frontier.here:
		var b := _button("Show the whole world" if _map_near else "A closer look", func():
			_map_near = not _map_near
			_rebuild(), _map_canvas)
		b.position = Vector2(MAP_SIDE + 30, MAP_SIDE - 52)
		b.custom_minimum_size = Vector2(300, 46)

## The column beside the chart: a compass, what is being tracked and how far off it is, and what the signs mean.
func _map_notes() -> Control:
	var col := VBoxContainer.new()
	col.position = Vector2(MAP_SIDE + 30, 0)
	col.custom_minimum_size = Vector2(1028 - MAP_SIDE - 30, 0)
	col.size.x = col.custom_minimum_size.x
	col.add_theme_constant_override("separation", 10)
	var space := Control.new()
	space.custom_minimum_size.y = 206
	col.add_child(space)
	var title := Game.job_title
	var text := ""
	if title == "" and Game.tracked_quest != "" and Game.is_quest_active(Game.tracked_quest):
		title = Game.quest_def(Game.tracked_quest)["title"]
		text = Game.objective_text(Game.tracked_quest)
	if title != "":
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UI.box(Color(0.1, 0.17, 0.26), 10, Vector2(18, 14)))
		col.add_child(card)
		var inside := VBoxContainer.new()
		card.add_child(inside)
		inside.add_child(UI.label(title.to_upper(), 22, UI.ORANGE, UI.title_font))
		if text != "":
			_text(text, 18, Color(0.93, 0.95, 0.96), inside)
		var target := Game.tracked_marker_node()
		if target and player:
			_text("%d metres away" % roundi(target.global_position.distance_to(player.global_position)), 16, Color(0.45, 0.92, 1.0), inside)
	_text("Orange diamond: where to go next\nBlue arrow: you\nM or Esc to close", 15, Color(0.6, 0.7, 0.75), col)
	return col

var _map_near := false        # only the part Jax is in, instead of everything
const OLD_LAND := 194.0       # how far the first land of a world reaches from its middle

## What the chart shows. Where there is a second land beyond the pass, both are on one sheet, each where it really is.
func _map_info() -> Dictionary:
	var info := _old_map()
	info["mid"] = Vector2.ZERO
	var places: Array = info["places"]
	if QuarterPlans.PLANS.has(Game.location):
		places = places + [[QuarterPlans.PLANS[Game.location]["name"], QuarterPlans.PLANS[Game.location]["at"]]]
	if Undermail.KIOSKS.has(Game.location):
		var k: Array = Undermail.KIOSKS[Game.location]
		places = places + [["The Undermail", Vector2(k[0], k[1])]]
	var f := Frontier.here
	if f:
		var there := f.places()
		if not _map_near:
			var all := Rect2(-OLD_LAND, -OLD_LAND, OLD_LAND * 2.0, OLD_LAND * 2.0).merge(Rect2(f.p.mid - Vector2.ONE * f.p.half, Vector2.ONE * f.p.half * 2.0))
			info["mid"] = all.get_center()
			info["half"] = maxf(all.size.x, all.size.y) * 0.5 + 6.0
			places = places + there.filter(func(q): return q[0] != "Way back")
		elif player and Frontier.inside(Indoors.spot(player).x, Indoors.spot(player).z, 1.0):
			info["title"] = f.p.title.to_upper()
			info["half"] = f.p.half
			info["mid"] = f.p.mid
			places = there
		else:
			places = places + [[f.p.title, f.p.out * 172.0 + f.p.side.abs() * f.p.gate_mid(172.0)]]
	info["places"] = places
	return info

func _old_map() -> Dictionary:
	var w := get_parent()
	if w and w.has_method("map_info"):
		return w.map_info()
	return {
		"title": "VERDANCE  -  SURVEY MAP", "half": Terrain.HALF_SIZE,
		"places": [["Landing site", Terrain.SHIP], ["Mossgate", Terrain.TOWN], ["Varn's camp", Terrain.CAMP],
		["Sunken Observatory", Terrain.RUINS], ["East grove", Terrain.GROVE], ["Western gully", Terrain.GULLY]],
	}

# The charts drawn so far, by what they show: [colours, heights, metres between contour lines]
var _charts := {}
var _sheet := {}             # the one on the drawing board

func _chart_key() -> String:
	if Frontier.here == null or not _map_near:
		return "all"
	var at := Indoors.spot(player) if player else Vector3.ZERO
	return "new" if Frontier.inside(at.x, at.z, 1.0) else "old"

func _lay_sheet(key: String) -> void:
	var info := _map_info()
	var n := 250 if key == "all" and Frontier.here else 200
	_sheet = {"key": key, "n": n, "i": 0, "half": float(info["half"]), "mid": info["mid"], "low": INF, "high": -INF,
		"tint": Image.create(n, n, false, Image.FORMAT_RGB8), "relief": Image.create(n, n, false, Image.FORMAT_RF)}

## Walks the world and notes the colour and height of the ground: the chart is drawn from that. It goes on for as long as it is
## given, in millionths of a second, and carries on from there the next time.
func _survey(time: int) -> void:
	var w := get_parent()
	var painted: bool = w != null and w.has_method("map_color")
	# Down in the Undermail the ground is a floor: the chart is still of the world above
	var floor_ := Terrain.height_override
	if Indoors.outside != Vector3.INF:
		Terrain.height_override = Indoors.surface
	var land := Frontier.here
	var n: int = _sheet["n"]
	var half: float = _sheet["half"]
	var mid: Vector2 = _sheet["mid"]
	var tint: Image = _sheet["tint"]
	var relief: Image = _sheet["relief"]
	var i: int = _sheet["i"]
	var until := Time.get_ticks_usec() + time
	while i < n * n and (i % 24 != 0 or Time.get_ticks_usec() < until):
		var x := i % n
		var y := i / n
		i += 1
		var wx := mid.x - half + (x + 0.5) * half * 2.0 / n
		var wz := mid.y - half + (y + 0.5) * half * 2.0 / n
		var beyond := land != null and wx * land.p.out.x + wz * land.p.out.y > 200.0
		if land:
			var l := land.p.local(wx, wz)
			if land.p.rim(l.x, l.y) > 1.02 if beyond else maxf(absf(wx), absf(wz)) > OLD_LAND + 6.5:
				# Bare paper round the edge of what has been surveyed
				relief.set_pixel(x, y, Color(-400.0, 0, 0))
				tint.set_pixel(x, y, Color(0.93, 0.85, 0.68))
				continue
		var h := maxf(Terrain.height_at(wx, wz), -110.0)
		relief.set_pixel(x, y, Color(h, 0, 0))
		if h > -50.0 and h > Terrain.water_level:
			_sheet["low"] = minf(_sheet["low"], h)
			_sheet["high"] = maxf(_sheet["high"], h)
		if beyond:
			tint.set_pixel(x, y, land.map_tint(wx, wz, h, land.road_distance(Vector2(wx, wz))))
		elif painted:
			tint.set_pixel(x, y, w.map_color(wx, wz))
		else:
			var pd := Terrain.path_distance(Vector2(wx, wz))
			tint.set_pixel(x, y, Color(0.75, 0.6, 0.4) if pd < 2.5 else Terrain.ground_color(wx, wz, h, pd))
	Terrain.height_override = floor_
	_sheet["i"] = i
	if i >= n * n:
		var low: float = _sheet["low"]
		var high: float = _sheet["high"]
		_charts[_sheet["key"]] = [ImageTexture.create_from_image(tint), ImageTexture.create_from_image(relief),
			clampf((high - low) / 9.0, 1.5, 12.0) if high > low else 4.0]
		_sheet = {}

## The big chart is drawn a little at a time once a level is up, so that it is there when it is wanted.
func _process(delta: float) -> void:
	if visible or _charts.has("all") or player == null:
		return
	_chart_wait -= delta
	if _chart_wait > 0.0:
		return
	if _sheet.is_empty():
		_lay_sheet("all")
	_survey(1400)

var _chart_wait := 5.0

func _chart() -> Array:
	var key := _chart_key()
	if not _charts.has(key):
		if _sheet.get("key", "") != key:
			_lay_sheet(key)
		_survey(1 << 40)
	return _charts[key]

func _draw_map() -> void:
	var side := MAP_SIDE
	var c := _map_canvas
	var info := _map_info()
	var half: float = info["half"]
	var mid: Vector2 = info["mid"]
	var to_map := func(p: Vector3) -> Vector2:
		return (Vector2((p.x - mid.x + half) / (half * 2.0), (p.z - mid.y + half) / (half * 2.0)) * side).clamp(Vector2(8, 8), Vector2(side - 8, side - 8))
	var ink := Color(0.16, 0.1, 0.08)
	var font := UI.bold_font
	var type := 13 if info["places"].size() > 11 else 15
	var tag := type + 7.0
	c.draw_rect(Rect2(0, 0, side, side), ink, false, 3.0)
	c.draw_rect(Rect2(7, 7, side - 14, side - 14), Color(ink, 0.55), false, 1.0)
	# Place names on little paper flags, kept clear of each other and of the edges
	var taken: Array[Rect2] = []
	var dots: Array = info["places"].map(func(q: Array) -> Vector2: return to_map.call(Vector3(q[1].x, 0, q[1].y)))
	for mp: Vector2 in dots:
		c.draw_circle(mp, 6.5 if type > 13 else 5.5, ink)
		c.draw_circle(mp, 4.0 if type > 13 else 3.3, Color(0.98, 0.9, 0.7))
	# Where to go next and where he is are kept clear too
	var marks: Array = dots.duplicate()
	for n in [Game.tracked_marker_node(), player]:
		if n:
			marks.append(to_map.call(Indoors.spot(n) if n == player else (n as Node3D).global_position))
	for pl in info["places"]:
		var mp: Vector2 = to_map.call(Vector3(pl[1].x, 0, pl[1].y))
		var wide := font.get_string_size(pl[0], HORIZONTAL_ALIGNMENT_LEFT, -1, type).x + 14.0
		var best := Rect2(mp + Vector2(11, -11), Vector2(wide, tag))
		best.position = best.position.clamp(Vector2(9, 9), Vector2(side - 9 - wide, side - 9 - tag))
		# First a place that covers nothing at all, then one that covers no other name
		for strict in [true, false]:
			var free := false
			for off in [Vector2(11, -11), Vector2(-11 - wide, -11), Vector2(-wide * 0.5, 11), Vector2(-wide * 0.5, -33), Vector2(11, 12), Vector2(11, -34),
					Vector2(-11 - wide, 12), Vector2(-11 - wide, -34), Vector2(24, -11), Vector2(-24 - wide, -11), Vector2(-wide * 0.5, 30),
					Vector2(-wide * 0.5, -52)]:
				var r := Rect2(mp + off, Vector2(wide, tag))
				if r.position.x > 8 and r.end.x < side - 8 and r.position.y > 8 and r.end.y < side - 8 and not taken.any(func(o: Rect2) -> bool: return o.intersects(r)) and \
						not (strict and marks.any(func(o: Vector2) -> bool: return o != mp and r.grow(6.0).has_point(o))):
					best = r
					free = true
					break
			if free:
				break
		taken.append(best)
		c.draw_rect(Rect2(best.position + Vector2(2, 2), best.size), Color(0, 0, 0, 0.3))
		c.draw_rect(best, Color(0.97, 0.91, 0.76, 0.94))
		c.draw_rect(best, ink, false, 1.2)
		c.draw_string(font, best.position + Vector2(7, type + 1.0), pl[0], HORIZONTAL_ALIGNMENT_LEFT, -1, type, ink)
	var target := Game.tracked_marker_node()
	if target and Indoors.outside == Vector3.INF:
		var tp: Vector2 = to_map.call(target.global_position)
		for r in [[14.0, ink], [11.0, Color(1.0, 0.55, 0.12)], [4.5, Color(1.0, 0.92, 0.7)]]:
			var k: float = r[0]
			c.draw_colored_polygon(PackedVector2Array([tp + Vector2(0, -k), tp + Vector2(k, 0), tp + Vector2(0, k), tp + Vector2(-k, 0)]), r[1])
	if player:
		var pp: Vector2 = to_map.call(Indoors.spot(player))
		var fwd := Vector2(-sin(player.yaw), -cos(player.yaw))
		var right := Vector2(-fwd.y, fwd.x)
		for r in [[1.35, ink], [1.0, Color(0.25, 0.85, 1.0)]]:
			var k: float = r[0]
			c.draw_colored_polygon(PackedVector2Array([pp + fwd * 15 * k, pp - fwd * 9 * k + right * 9 * k, pp - fwd * 4 * k,
				pp - fwd * 9 * k - right * 9 * k]), r[1])
	# Compass rose
	var o := Vector2(side + 30 + (1028.0 - side - 30.0) * 0.5, 100)
	c.draw_arc(o, 74, 0, TAU, 64, Color(UI.ORANGE, 0.9), 3.0, true)
	c.draw_arc(o, 64, 0, TAU, 64, Color(1, 1, 1, 0.25), 1.5, true)
	for k in 32:
		var d := Vector2.from_angle(k * TAU / 32.0)
		c.draw_line(o + d * 64, o + d * (70 if k % 4 else 58), Color(1, 1, 1, 0.45), 1.5, true)
	for k in [1, 3, 5, 7, 0, 2, 4, 6]:
		var a: float = k * TAU / 8.0 - PI * 0.5
		var tip := Vector2.from_angle(a) * (56.0 if k % 2 == 0 else 34.0)
		var l := Vector2.from_angle(a - PI / 8.0 * (1.0 if k % 2 else 2.0)) * (9.0 if k % 2 else 13.0)
		var r2 := Vector2.from_angle(a + PI / 8.0 * (1.0 if k % 2 else 2.0)) * (9.0 if k % 2 else 13.0)
		var tone := UI.ORANGE if k == 0 else (Color(0.95, 0.9, 0.78) if k % 2 == 0 else Color(0.55, 0.62, 0.68))
		c.draw_colored_polygon(PackedVector2Array([o, o + l, o + tip]), tone)
		c.draw_colored_polygon(PackedVector2Array([o, o + tip, o + r2]), tone.darkened(0.35))
	for k in 4:
		var letter: String = ["N", "E", "S", "W"][k]
		var at := o + Vector2.from_angle(k * TAU / 4.0 - PI * 0.5) * 90.0
		var ls := UI.title_font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
		c.draw_string(UI.title_font, at + Vector2(-ls.x * 0.5, 8), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UI.ORANGE if k == 0 else UI.CREAM)

# ------------------------------------------------------------------ shop
func _build_shop() -> void:
	_title(shop_title)
	_text("You have %d credits." % Game.credits, 20, Color(1.0, 0.85, 0.4))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1100, 570)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_content.add_child(scroll)
	var shelves := VBoxContainer.new()
	shelves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shelves.add_theme_constant_override("separation", 12)
	scroll.add_child(shelves)
	var grids := {}
	for shelf in ["pip", "jax"]:
		shelves.add_child(UI.label({"jax": "FOR JAX", "pip": "FOR PIP"}[shelf], 22, {"jax": UI.ORANGE, "pip": UI.CYAN}[shelf], UI.title_font))
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 20)
		g.add_theme_constant_override("v_separation", 10)
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		shelves.add_child(g)
		grids[shelf] = g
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
		if String(item["id"]).begins_with("ship_") and not Game.flags.has("launched"):
			continue
		if item["id"] in ["glider", "postmark"] and not Game.flags.has(item["id"]):
			continue
		var cost: int = 0 if maxed else item["cost"][min(rank, item["cost"].size() - 1)]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UI.box(Color(0.1, 0.15, 0.23), 12, Vector2(14, 10)))
		grids["pip" if item["id"] in ["pip", "pip_trigger", "pip_patch", "pip_pop", "uplink"] else "jax"].add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		var pic: String = {"tether": "link", "uplink": "broadcast", "glider": "parachute", "postmark": "stamp", "ship_guns": "crosshair",
			"ship_shield": "shield", "ship_engine": "rocket-launch", "ship_missiles": "paper-plane-tilt", "armor": "shield",
			"quiver": "package", "refill": "package", "medkit": "first-aid-kit", "pip_trigger": "lightning", "pip_patch": "first-aid-kit",
			"pip_pop": "star"}.get(item["id"], "gun_" + item["id"])
		row.add_child(UI.image(pic, Vector2(104, 70) if pic.begins_with("gun_") else Vector2(104, 52), Color.WHITE if pic.begins_with("gun_") else UI.ORANGE))
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(384, 0)
		row.add_child(box)
		var rank_text := "" if item["max"] > 10 else "   Rank %d/%d" % [rank, item["max"]]
		_text(item["name"] + rank_text, 19, UI.CYAN, box)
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
		"quiver": return int((Game.max_thorns - 12) / 6)
		"refill", "medkit": return 0
	return Game.upgrades.get(id, 0)

func _buy(item: Dictionary, cost: int) -> void:
	if Game.credits < cost:
		return
	Game.credits -= cost
	match item["id"]:
		"quiver":
			Game.max_thorns += 6
			Game.thorns += 6
		"refill":
			Game.thorns = Game.max_thorns
		"medkit":
			Game.health = Game.max_health
		_:
			Game.upgrades[item["id"]] = Game.upgrades.get(item["id"], 0) + 1
	Game.stats_changed.emit()
	Sfx.play("coin", 0.0)
	Sfx.play("objective", -6.0)
	_rebuild()
