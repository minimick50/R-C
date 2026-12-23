class_name Pastime
extends Node3D
## What the small games have in common: words and a clock on the screen, keeping Jax where he is while one is on, and scores that
## are remembered.

var w: Node3D
var busy := false
var _player: Player
var _ui: CanvasLayer
var _words: Label
var _clock: Label
var _hint: Label
var _said := 0.0
var _keep := ""

func him() -> Player:
	if _player == null or not is_instance_valid(_player):
		_player = w.player
	return _player

func hud(hint := "") -> void:
	if _ui == null:
		_ui = CanvasLayer.new()
		_ui.layer = 6
		add_child(_ui)
		var root := Control.new()
		root.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(root)
		_words = _line(root, 32, Control.PRESET_CENTER_BOTTOM, -188.0)
		_hint = _line(root, 17, Control.PRESET_CENTER_BOTTOM, -96.0)
		_hint.add_theme_color_override("font_color", UI.MUTED.lightened(0.3))
		_clock = _line(root, 38, Control.PRESET_CENTER_TOP, 0.0)
		_clock.offset_top = 92.0
	_ui.visible = true
	_hint.text = hint
	_words.text = ""
	_clock.text = ""

func _line(root: Control, size: int, where: int, lift: float) -> Label:
	var l := UI.label("", size, UI.CREAM)
	l.set_anchors_preset(where)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if where == Control.PRESET_CENTER_BOTTOM:
		l.grow_vertical = Control.GROW_DIRECTION_BEGIN
		l.offset_bottom = lift
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.1, 0.9))
	root.add_child(l)
	return l

func hud_off() -> void:
	if _ui:
		_ui.visible = false

## Words across the middle of the screen. With a time they go away again, and whatever was there before comes back.
func say(s: String, color := UI.CREAM, time := 0.0) -> void:
	_words.text = s
	_words.add_theme_color_override("font_color", color)
	_said = time
	if time <= 0.0:
		_keep = s

func clock(s: String, color := UI.CREAM) -> void:
	_clock.text = s
	_clock.add_theme_color_override("font_color", color)

func _fade_words(delta: float) -> void:
	if _said > 0.0:
		_said -= delta
		if _said <= 0.0:
			say(_keep)

## The level gives him back his legs a moment after this was last called.
func hold_still() -> void:
	w._ui_cooldown = 0.3
	him().controls_enabled = false

func foes_near(at: Vector3, r: float) -> bool:
	for e in get_tree().get_nodes_in_group("enemy"):
		if (e as Node3D).global_position.distance_to(at) < r and not ("_dead" in e and e._dead):
			return true
	return false

static func best(id: String) -> float:
	return float(Game.flags.get("best_" + id, 0.0))

## Remembers a score if it beats the last one. Says whether it did.
static func keep(id: String, score: float, lower_wins := false) -> bool:
	var was := best(id)
	if was != 0.0 and (score >= was if lower_wins else score <= was):
		return false
	Game.flags["best_" + id] = score
	Game.save_game()
	return true

static func won(id: String) -> bool:
	return Game.flags.has("won_" + id)

## Pays out: the big prize the first time, a small one after that. Says whether this was the first time.
static func prize(id: String, first: int, again: int, xp := 140) -> bool:
	if won(id):
		Game.add_credits(again)
		Sfx.sting("item")
		return false
	Game.flags["won_" + id] = true
	Game.add_credits(first)
	Game.add_xp(xp)
	Sfx.sting("mission")
	Game.save_game()
	return true
