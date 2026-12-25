class_name Coach
extends Control
## The controls, taught one at a time: a small card with the key on it, which stays until he has done it. A new game asks for it
## (Game.flags["coach"] = 1); a game that began without it never sees one. What has been learnt is kept with the save.

## [name, what it does]. The first one that is wanted and has not been done yet is the one on show.
const CARDS := [["move", "Walk"], ["look", "Look around"], ["jump", "Jump, and again in the air"], ["sprint", "Run"], ["fire", "Fire"], ["aim", "Take aim"],
	["melee", "Swing the hammer"], ["dodge", "Dodge. Hold it to slide"], ["swap", "Change weapons"], ["map", "See the map"]]
const PATIENCE := 45.0           # after this long he plainly does not need telling

var _id := ""
var _what := ""
var _show := 0.0
var _done_t := 0.0
var _seen_t := 0.0
var _rest := 0.0
var _sum := 0.0
var _was := 0.0
var _held := {}
var _box: StyleBoxFlat
var _cap: StyleBoxFlat
var _under: StyleBoxFlat

func _ready() -> void:
	name = "Coach"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = UI.box(UI.PANEL, 14)
	_cap = UI.box(UI.CREAM, 7)
	_under = UI.box(Color(0.55, 0.5, 0.42), 7)

static func keys(id: String) -> Array:
	match id:
		"move": return ["LEFT STICK"] if UI.using_pad else ["W", "A", "S", "D"]
		"look": return ["RIGHT STICK"] if UI.using_pad else ["MOUSE"]
		"sprint": return ["L3"] if UI.using_pad else ["SHIFT"]
		"swap": return ["LB", "RB"] if UI.using_pad else ["1", "2", "WHEEL"]
	return [UI.key(id)]

func _wanted(id: String, p: Player) -> bool:
	match id:
		"fire", "aim", "melee": return Game.weapons.has("blaster")
		"swap": return Game.weapons.size() > 2
		"map": return Game.weapons.has("blaster") and (Game.quest_stage("touchdown") > 0 or Game.is_quest_done("touchdown"))
		"dodge":
			for e in get_tree().get_nodes_in_group("enemy"):
				if e is Node3D and (e as Node3D).global_position.distance_to(p.global_position) < 15.0:
					return true
			return false
	return true

func _start(id: String, what: String, p: Player) -> void:
	_id = id
	_what = what
	_sum = 0.0
	_seen_t = 0.0
	_done_t = 0.0
	_held.clear()
	_was = {"look": p.yaw, "dodge": float(p._dodges)}.get(id, 0.0)

## Whether a key has gone down since the last look.
func _tap(action: String) -> bool:
	var down := Input.is_action_pressed(action)
	var new: bool = down and not _held.get(action, true)
	_held[action] = down
	return new

## True once he has done enough of what the card asks for.
func _learnt(delta: float, p: Player) -> bool:
	match _id:
		"move": _sum += Vector2(p.velocity.x, p.velocity.z).length() * delta / 5.0
		"look": _sum = absf(p.yaw - _was) / 1.0
		"jump":
			if _tap("jump"):
				_sum += 1.0 if not p.is_on_floor() and _was > 0.0 else 0.25
			_was = 1.0 if not p.is_on_floor() else 0.0
		"sprint": _sum += delta if Input.is_action_pressed("sprint") and Vector2(p.velocity.x, p.velocity.z).length() > 3.0 else 0.0
		"fire": _sum += delta * 4.0 if Input.is_action_pressed("fire") else 0.0
		"aim": _sum += delta * 2.0 if Input.is_action_pressed("aim") else 0.0
		"melee": _sum += 0.5 if _tap("melee") else 0.0
		"dodge": _sum = float(p._dodges) - _was
		"map": _sum += 1.0 if _tap("map") else 0.0
		"swap":
			for a in ["weapon_next", "weapon_prev", "weapon_1", "weapon_2", "weapon_3", "weapon_4"]:
				if _tap(a):
					_sum += 1.0
	return _sum >= 1.0

func _process(delta: float) -> void:
	if int(Game.flags.get("coach", 0)) != 1:
		visible = false
		return
	var w := get_tree().current_scene
	var p: Player = w.get("player") if w and "player" in w else null
	var free: bool = p != null and is_instance_valid(p) and p.controls_enabled and not get_tree().paused and not Game.in_menu
	visible = free or _show > 0.01
	_show = move_toward(_show, 1.0 if free and _id != "" and _rest <= 0.0 else 0.0, delta * 4.0)
	queue_redraw()
	if not free:
		return
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			_id = ""
		return
	if _done_t > 0.0:
		_done_t -= delta
		if _done_t <= 0.0:
			_rest = 0.8
		return
	if _id == "":
		var left := false
		for c: Array in CARDS:
			if Game.flags.has("coach_" + c[0]):
				continue
			left = true
			if _wanted(c[0], p):
				_start(c[0], c[1], p)
				break
		if not left:
			Game.flags["coach"] = 2
		return
	_seen_t += delta
	var ok := _learnt(delta, p)
	if ok or _seen_t > PATIENCE:
		Game.flags["coach_" + _id] = true
		_done_t = 0.9 if ok else 0.01
		if ok:
			Sfx.play("ui", -6.0, 1.25)

func _draw() -> void:
	if _show <= 0.01 or _id == "":
		return
	var font := UI.bold_font
	var caps := keys(_id)
	var wide := 26.0
	var each := []
	for k: String in caps:
		var kw := maxf(34.0, font.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 20.0)
		each.append(kw)
		wide += kw + 6.0
	var tw := font.get_string_size(_what, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
	wide += tw + 28.0 + (30.0 if _done_t > 0.0 else 0.0)
	var ease_ := 1.0 - pow(1.0 - _show, 3.0)
	var at := Vector2((size.x - wide) * 0.5, size.y * 0.79 + (1.0 - ease_) * 26.0)
	draw_set_transform(Vector2.ZERO)
	modulate.a = ease_
	draw_style_box(_box, Rect2(at, Vector2(wide, 58)))
	var x := at.x + 16.0
	for i in caps.size():
		draw_style_box(_under, Rect2(x, at.y + 15, each[i], 32))
		draw_style_box(_cap, Rect2(x, at.y + (12 if _done_t <= 0.0 else 14), each[i], 32))
		draw_string(font, Vector2(x, at.y + (35 if _done_t <= 0.0 else 37)), caps[i], HORIZONTAL_ALIGNMENT_CENTER, each[i], 20, UI.NAVY)
		x += each[i] + 6.0
	x += 10.0
	draw_string(font, Vector2(x, at.y + 37), _what, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, UI.GREEN if _done_t > 0.0 else Color.WHITE)
	if _done_t > 0.0:
		var t := Vector2(x + tw + 14.0, at.y + 29.0)
		draw_polyline(PackedVector2Array([t, t + Vector2(6, 7), t + Vector2(18, -8)]), UI.GREEN, 4.0, true)
