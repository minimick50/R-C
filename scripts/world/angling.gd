class_name Angling
extends Node3D
## A quiet place to fish on every world. Cast, wait for the float to go under, strike, then reel while the fish rests and ease off
## while it pulls. What is caught goes into the tank on the Tuppence. The fish are in fish.gd.

## Where to stand, which way the water is, how far out the float lands, how high the water lies ("pond": make one), and its colour.
const SPOTS := {
	"verdance": [Vector2(-9, 42.6), Vector2(0, 1), 6.0, -1.4, Color(0.3, 0.62, 0.6)],
	"halcyon": [Vector2(-9, 66.2), Vector2(0, 1), 6.5, 15.0, Color(0.9, 0.85, 0.95)],
	"tessaly": [Vector2(59.4, 23.5), Vector2(0.5, 0.866), 2.2, 0.0, Color(0.1, 0.24, 0.36)],
	"solenne": [Vector2(20.6, 60.0), Vector2(0.985, -0.172), 5.5, 0.62, Color(0.25, 0.6, 0.65)],
	"embrys": [Vector2(-46, 29), Vector2(0.383, -0.924), 6.0, 0.6, Color(1.0, 0.45, 0.15)],
	"oriel": [Vector2(118.7, 133.0), Vector2(-1, 0), 5.2, 0.0, Color(0.35, 0.88, 0.85)],
	"kaldra": [Vector2(-52, 69), "pond", 4.0, 0.0, Color(0.42, 0.5, 0.4)],
	"meridian": [Vector2(-45, 76), "pond", 4.0, 0.0, Color(0.24, 0.22, 0.46)],
	"seren": [Vector2(-36, 144.4), Vector2(0, 1), 6.5, 7.5, Color(0.9, 0.95, 1.0)],
	"haven": [Vector2(-77.2, 56.4), Vector2(0.383, -0.924), 6.0, 0.0, Color(0.32, 0.62, 0.66)],
	"vesper": [Vector2(-108, 99), "pond", 4.0, 0.0, Color(0.26, 0.36, 0.44)],
	"farthing": [Vector2(-93, 79), "pond", 4.0, 0.0, Color(0.4, 0.62, 0.64)],
	"jubilee": [Vector2(-83, 116), "pond", 4.0, 0.0, Color(0.36, 0.7, 0.86)],
}
const HOMES := {"kaldra": Vector2(-58, 96), "meridian": Vector2(-60, 100), "vesper": Vector2(-120, 120), "farthing": Vector2(-96, 100),
	"jubilee": Vector2(-92, 98)}
const POND := 3.5
const PAY := [0, 15, 40, 100]
const STRIKE := 0.95             # how long there is to strike
const REEL := 0.24               # how much of the line comes in each second
const SNAP := 1.0

var w: Node3D
var world := ""
var busy := false
var state := ""                  # "cast", "wait", "bite", "fight", "show"
var stand := Vector3.ZERO
var out := Vector3.FORWARD
var fish: Array = []
var line := 1.0                  # how much is still out
var strain := 0.0
var pulling := false
var _float: Node3D
var _rod: Node3D
var _tip: Node3D
var _string: MeshInstance3D
var _where := Vector3.ZERO
var _t := 0.0
var _next := 0.0
var _nibble := 0.0
var _player: Player
var _ui: CanvasLayer
var _bars: Array[ColorRect] = []
var _words: Label
var _panel: Control
var _shown: Node3D
var _hp := 0.0
var _held := false

static func add_to(scene: Node) -> void:
	if scene == null or not ("player" in scene) or not SPOTS.has(Game.location) or scene.has_node("Angling") or not scene.has_method("_talk"):
		return
	var a := Angling.new()
	a.name = "Angling"
	a.world = Game.location
	a.w = scene
	scene.add_child(a)

func _ready() -> void:
	var s: Array = SPOTS[world]
	var p: Vector2 = s[0]
	var water: float = s[3]
	if s[1] is String:
		var way: Vector2 = (p - (HOMES[world] as Vector2)).normalized()
		_pond(p, s[4])
		water = Terrain.height_at(p.x, p.y) + 0.14
		p -= way * (POND + 0.75)
		out = Vector3(way.x, 0, way.y)
	else:
		out = Vector3(s[1].x, 0, s[1].y)
	stand = Vector3(p.x, 0.95 if world == "oriel" else maxf(Terrain.height_at(p.x, p.y), Terrain.height_at(p.x - out.x * 1.2, p.y - out.z * 1.2)) + 0.09, p.y)
	_where = Vector3(p.x, water, p.y) + out * float(s[2])
	if world == "tessaly":
		_where.y = Terrain.height_at(_where.x, _where.z) + 0.12
	if world != "oriel":
		# Never more than a step up from the bank behind
		stand.y = minf(stand.y, Terrain.height_at(p.x - out.x * 1.75, p.y - out.z * 1.75) + 0.2)
	StarFloor.keep_clear(self, p, 2.0)
	_furnish(s[4])
	Interactable.create(self, stand + Vector3.UP * 0.9, "Cast a line", begin, 2.6, func(): return not busy and Game.job_title == "")

func _side() -> Vector3:
	return out.cross(Vector3.UP).normalized()

func _pond(p: Vector2, tint: Color) -> void:
	var c := Vector3(p.x, Terrain.height_at(p.x, p.y), p.y)
	var stone := Build.mat({"kaldra": Color(0.5, 0.4, 0.34), "meridian": Color(0.5, 0.44, 0.54), "vesper": Color(0.44, 0.44, 0.48),
		"farthing": Color(0.72, 0.64, 0.54), "jubilee": Color(0.85, 0.5, 0.62)}[world], 0.9, 0.0, 0.0, "stone")
	Build.cyl(self, POND, 0.06, Build.mat(Color(tint, 0.86), 0.04, 0.3), c + Vector3(0, 0.12, 0), Vector3.ZERO, -1.0,
		40).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.cyl(self, POND, 0.03, Build.mat(tint.darkened(0.6), 0.9), c + Vector3(0, 0.05, 0), Vector3.ZERO, -1.0,
		40).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	StarFloor.keep_clear(self, p, POND + 0.8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(world)
	var body := StaticBody3D.new()
	add_child(body)
	for k in 24:
		var a := k * TAU / 24.0
		var at := c + Vector3(sin(a), 0, cos(a)) * (POND + rng.randf_range(0.05, 0.25))
		var s := rng.randf_range(0.85, 1.25)
		Build.sphere(self, 0.5 * s, stone, at, Vector3(1.0, rng.randf_range(0.5, 0.75), 0.8), 10).rotation = Vector3(rng.randf_range(-0.2, 0.2), a, 0)
	for k in 5:
		var a := rng.randf() * TAU
		Foliage.single(self, "grass_dry" if world in ["kaldra", "farthing"] else "grass_mint",
			c + Vector3(sin(a), 0.05, cos(a)) * (POND - 0.5), rng.randf_range(1.2, 1.8), a)

func _furnish(_tint: Color) -> void:
	var wood := Build.mat(Color(0.56, 0.42, 0.3), 0.85, 0.0, 0.0, "planks")
	var dark := Structures.m_wood_dark()
	var side := _side()
	if world == "oriel":
		# A step off the side of the divers' jetty
		var step := Build.solid_box(self, Vector3(2.4, 0.16, 2.2), wood, stand + Vector3(0.0, -0.09, 0), Vector3.ZERO)
		step.name = "Step"
		for z in [-0.9, 0.9]:
			Build.cyl(self, 0.09, 2.0, dark, stand + Vector3(-1.05, -0.7, z), Vector3.ZERO, -1.0, 8)
	else:
		# Something flat to stand on, however steep the bank
		var stage := StaticBody3D.new()
		add_child(stage)
		stage.position = stand + out * 0.1
		stage.basis = Basis(side, Vector3.UP, -out)
		Build.collider_box(stage, Vector3(2.5, 0.2, 2.6), Vector3(0, -0.1, 0))
		for k in 6:
			Build.box(stage, Vector3(2.5 + (k % 3) * 0.05, 0.09, 0.4), wood, Vector3((k % 2) * 0.03, -0.045, -1.08 + k * 0.43),
				Vector3(0, (k % 3 - 1) * 0.8, 0))
		for x in [-1.1, 1.1]:
			for z in [-1.05, 1.05]:
				Build.cyl(stage, 0.09, 3.0, dark, Vector3(x, -1.32, z), Vector3.ZERO, 0.07, 8)
	# The rod stands in a forked rest, and bends from there
	var foot := stand + out * 0.95 + side * 0.34
	Build.cyl(self, 0.035, 0.8, dark, foot + Vector3(0, 0.36, 0), Vector3.ZERO, -1.0, 8)
	_rod = Node3D.new()
	add_child(_rod)
	_rod.position = foot + Vector3(0, 0.72, 0)
	_rod.basis = Basis.looking_at(out, Vector3.UP)
	var last: Node3D = _rod
	var cane := Build.mat(Color(0.78, 0.58, 0.32), 0.5)
	Build.cyl(_rod, 0.05, 0.55, Build.mat(Color(0.3, 0.2, 0.15), 0.8, 0.0, 0.0, "leather"), Vector3(0, -0.1, 0.32), Vector3(-62, 0, 0), 0.04, 10)
	Build.torus(_rod, 0.05, 0.13, Postlands.m_brass(), Vector3(0.09, -0.06, 0.2), Vector3(0, 0, 90))
	for k in 6:
		# Each joint hangs from the one before, so a small turn at every one makes a curve
		var j := Build.pivot(last, Vector3.ZERO if k == 0 else Vector3(0, 0.42, 0), Vector3(-34.0 if k == 0 else 0.0, 0, 0))
		j.name = "Joint%d" % k
		Build.cyl(j, 0.03 - k * 0.0038, 0.44, cane, Vector3(0, 0.21, 0), Vector3.ZERO, 0.027 - k * 0.0038, 8)
		last = j
	_tip = Build.pivot(last, Vector3(0, 0.42, 0))
	_string = MeshInstance3D.new()
	var thread := CylinderMesh.new()
	thread.top_radius = 0.006
	thread.bottom_radius = 0.006
	thread.height = 1.0
	thread.radial_segments = 5
	_string.mesh = thread
	_string.material_override = Build.mat(Color(0.95, 0.95, 0.92), 0.4)
	_string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_string)
	_string.visible = false
	_float = Node3D.new()
	add_child(_float)
	Build.sphere(_float, 0.11, Build.mat(Color(0.95, 0.25, 0.2), 0.3), Vector3(0, 0.05, 0), Vector3(1, 1, 1), 14)
	Build.sphere(_float, 0.108, Build.mat(Color(0.97, 0.96, 0.92), 0.3), Vector3(0, 0.0, 0), Vector3(1.01, 0.9, 1.01), 14)
	Build.cyl(_float, 0.014, 0.2, Build.mat(Color(0.95, 0.25, 0.2), 0.4), Vector3(0, 0.2, 0), Vector3.ZERO, -1.0, 6)
	_float.visible = false
	# A bucket, a stool, and the angler's book on a post
	var stool := Build.pivot(self, stand - side * 0.86 - out * 0.55)
	Build.cyl(stool, 0.24, 0.07, wood, Vector3(0, 0.44, 0), Vector3.ZERO, -1.0, 18)
	for k in 3:
		var a := k * TAU / 3.0
		Build.cyl(stool, 0.03, 0.46, dark, Vector3(sin(a) * 0.15, 0.21, cos(a) * 0.15), Vector3(cos(a) * 9.0, 0, -sin(a) * 9.0), 0.024, 8)
	var pail := Build.pivot(self, stand + side * 0.95 - out * 0.25)
	Build.cyl(pail, 0.17, 0.32, Build.mat(Color(0.62, 0.66, 0.7), 0.35, 0.7), Vector3(0, 0.12, 0), Vector3.ZERO, 0.22, 16)
	Build.torus(pail, 0.2, 0.235, Build.mat(Color(0.5, 0.54, 0.58), 0.35, 0.7), Vector3(0, 0.28, 0))
	var post := stand + side * (1.06 if world != "oriel" else 0.95) - out * (0.95 if world != "oriel" else -0.7)
	var b := Build.pivot(self, post, Vector3(0, rad_to_deg(atan2(-out.x, -out.z)), 0))
	Build.cyl(b, 0.06, 1.3, dark, Vector3(0, 0.6, 0), Vector3.ZERO, -1.0, 8)
	Build.box(b, Vector3(0.66, 0.05, 0.5), wood, Vector3(0, 1.24, 0), Vector3(28, 0, 0))
	for s in [-1, 1]:
		Build.box(b, Vector3(0.27, 0.035, 0.38), Build.mat(Color(0.96, 0.92, 0.82), 0.85), Vector3(0.14 * s, 1.285, 0.01), Vector3(28, 0, -4.0 * s))
	Build.box(b, Vector3(0.7, 0.42, 0.05), Build.mat(Color(0.16, 0.4, 0.5), 0.7, 0.0, 0.0, "paint"), Vector3(0, 1.72, -0.12))
	Build.cyl(b, 0.04, 0.5, dark, Vector3(0, 1.45, -0.14), Vector3.ZERO, -1.0, 8)
	var badge := Fish.body(b, Fish.KINDS["oriel"][0], 1.25)
	badge.position = Vector3(0.02, 1.72, -0.06)
	badge.rotation.y = PI * 0.5
	Interactable.create(self, post + Vector3.UP * 1.1, "Read the angler's book", _book, 1.5, func(): return not busy)

func _book() -> void:
	var lines := []
	for k in Fish.KINDS[world]:
		if Fish.caught(k[0]):
			lines.append(["Angler's book", "%s. Best: %d cm. \"%s\"" % [String(k[1]).to_upper(), Fish.best(k[0]), k[10]]])
		else:
			lines.append(["Angler's book", "%s  (not caught yet)" % ["A common one, by the look of the drawing.",
				"Somebody has drawn something slightly unusual.", "The page is blank, but for the words: YOU'LL KNOW."][int(k[7]) - 1]])
	lines.append(["Angler's book", "Kinds caught, all told: %d of %d. They're all in the tank aboard the Tuppence." % [Fish.count(), Fish.all().size()]])
	w._talk(lines)

# ------------------------------------------------------------------ fishing
func begin() -> void:
	if busy:
		return
	_player = w.player
	busy = true
	state = "cast"
	_t = 0.0
	_held = true
	_hp = Game.health
	_hold_still()
	_player.velocity = Vector3.ZERO
	_player.global_position = stand + Vector3(0, 0.08, 0) - out * 0.15
	_player._facing = atan2(out.x, out.z)
	_player.model.rotation.y = _player._facing
	_player.yaw = atan2(-out.x, -out.z) + 0.35
	_player.pitch = -0.2
	if _ui == null:
		_make_ui()
	_ui.visible = true
	_panel.visible = false
	_say("")
	_float.visible = true
	_string.visible = true
	Sfx.play_at("jax_jump_spring", stand, -10.0, 1.7)

func stop(why := "") -> void:
	if not busy:
		return
	busy = false
	state = ""
	_float.visible = false
	_string.visible = false
	_bend(0.0, 1.0)
	if _shown:
		_shown.queue_free()
		_shown = null
	if _ui:
		_ui.visible = false
	if why != "":
		Game.notify.emit(why, Color(0.85, 0.9, 0.95))

## The level hands him back his legs a moment after this was last called.
func _hold_still() -> void:
	w._ui_cooldown = 0.35
	_player.controls_enabled = false

func _pick() -> Array:
	var kinds: Array = Fish.KINDS[world]
	var roll := randf()
	# The rare one gets less shy as the others are caught
	var shy := 0.09 + 0.05 * Fish.count(world)
	if roll < shy:
		return kinds[2]
	return kinds[1] if roll < shy + 0.32 else kinds[0]

func _down() -> bool:
	return Input.is_action_pressed("interact") or Input.is_action_pressed("jump") or Input.is_action_pressed("fire")

func _process(delta: float) -> void:
	if not busy:
		return
	if get_tree().paused:
		return
	if _player.dead or Game.health < _hp - 0.5 or _player.global_position.distance_to(stand) > 3.0:
		stop("The line comes in empty.")
		return
	_hold_still()
	_t += delta
	var pressed := _down()
	var struck := pressed and not _held
	_held = pressed
	if Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("move_back"):
		stop()
		return
	var bob := sin(_t * 2.3) * 0.025
	match state:
		"cast":
			var u := clampf(_t / 0.75, 0.0, 1.0)
			_float.global_position = _tip.global_position.lerp(_where, u) + Vector3.UP * sin(u * PI) * 1.8
			_bend(-0.5 * (1.0 - u), delta * 12.0)
			if u >= 1.0:
				state = "wait"
				_t = 0.0
				_next = randf_range(2.4, 6.5)
				_nibble = randf_range(1.0, 2.2) if randf() < 0.65 else 99.0
				_plop(0.5)
				_say("Wait for it to go under...")
		"wait":
			_float.global_position = _where + Vector3.UP * bob
			_bend(0.04, delta * 4.0)
			if _t > _nibble and _t < _nibble + 0.22:
				_float.global_position.y -= 0.07
			elif _t > _nibble + 0.22 and _nibble < 50.0:
				_nibble = _t + randf_range(0.7, 2.0) if randf() < 0.5 else 99.0
				Sfx.play_at("ui", _where, -10.0, 1.6)
			if struck and _t > 0.4:
				state = "cast"
				_t = 0.0
				_say("Too soon!")
				Sfx.play_at("ui", stand, -4.0, 0.7)
			elif _t > _next:
				state = "bite"
				_t = 0.0
				fish = _pick()
				_plop(1.0)
				Sfx.play_at("objective", stand, 0.0, 1.5)
				_say("NOW!", true)
		"bite":
			_float.global_position = _where + Vector3.DOWN * (0.3 + 0.05 * sin(_t * 30.0))
			_bend(0.35, delta * 14.0)
			if struck:
				state = "fight"
				_t = 0.0
				line = 1.0
				strain = 0.15
				pulling = false
				_next = randf_range(0.7, 1.3)
				_panel.visible = true
				_say("Hold to reel. Let go when it pulls!")
			elif _t > STRIKE:
				state = "cast"
				_t = 0.0
				_say("Gone, and the bait with it.")
		"fight":
			_fight(delta, pressed)
		"show":
			if _shown:
				_shown.rotation.y += delta * 1.6
			if (_t > 0.9 and struck) or _t > 4.5:
				stop()
	_draw_line()

func _fight(delta: float, reeling: bool) -> void:
	var rare: int = fish[7]
	_next -= delta
	if _next <= 0.0:
		pulling = not pulling
		_next = randf_range(0.75, 1.15) + rare * randf_range(0.0, 0.22) if pulling else randf_range(1.5, 2.6) - rare * 0.22
		if pulling:
			Sfx.play_at("ui", stand, 0.0, 0.6)
	if reeling:
		line -= REEL * (0.35 if pulling else 1.0) * delta * (1.12 - rare * 0.08)
		strain += (0.95 + rare * 0.16 if pulling else 0.1) * delta
	else:
		line += (0.07 + rare * 0.02 if pulling else 0.015) * delta
		strain -= (0.55 if pulling else 0.95) * delta
	line = clampf(line, 0.0, 1.0)
	strain = clampf(strain, 0.0, SNAP)
	var swing := _side() * sin(_t * (3.2 if pulling else 1.1)) * (1.1 if pulling else 0.4) * line
	_float.global_position = (stand + out * 1.6).lerp(_where, 0.25 + 0.75 * line) * Vector3(1, 0, 1) + Vector3(0, _where.y - 0.05, 0) + swing
	_bend(0.22 + strain * 0.75, delta * 10.0)
	if fmod(_t, 0.28) < delta and pulling:
		_plop(0.6)
	_bars[0].size.x = 296.0 * (1.0 - line)
	_bars[1].size.x = 296.0 * strain
	_bars[1].color = UI.GREEN.lerp(UI.GOLD, clampf(strain * 2.0, 0.0, 1.0)).lerp(UI.RED, clampf(strain * 2.0 - 1.0, 0.0, 1.0))
	_say("It's pulling! Ease off!" if pulling else "Reel!", pulling)
	if strain >= SNAP:
		Sfx.play_at("clang", stand, -4.0, 1.9)
		stop("Snap! There goes the line. Ease off when it pulls.")
	elif line <= 0.0:
		_land()

func _land() -> void:
	state = "show"
	_t = 0.0
	_panel.visible = false
	var id: String = fish[0]
	var first := not Fish.caught(id)
	var cm := int(round(lerpf(fish[8], fish[9], pow(randf(), 1.5))))
	var record := cm > Fish.best(id)
	if record:
		Game.flags["fish_" + id] = cm
	var pay: int = PAY[fish[7]] + (50 if first else 0)
	Game.add_credits(pay)
	if first:
		Game.add_xp(20 * int(fish[7]))
	if record:
		Game.save_game()
	_plop(1.6)
	_float.visible = false
	_string.visible = false
	_shown = Fish.body(self, fish, 1.15)
	_shown.global_position = _where
	var to := stand + Vector3.UP * 2.35 + out * 0.75
	var t := create_tween()
	t.tween_property(_shown, "global_position", (_where + to) * 0.5 + Vector3.UP * 1.6, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(_shown, "global_position", to, 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_player.model.cheer()
	Sfx.sting("mission" if fish[7] == 3 and first else "item")
	Sfx.play_at("complete" if first else "pickup", stand, 0.0, 1.1)
	_say("%s%s\n%d cm%s   +%d credits" % ["NEW!  " if first else "", fish[1], cm, "  (a record!)" if record and not first else "", pay], true)
	if first and Fish.count() == 1:
		Game.say("Pip", "A FISH! Can we keep it? There's room on the ship. I'll make it a little window.")
	elif first and fish[7] == 3:
		Game.say("Pip", String(fish[10]))
	elif first and Fish.count() == Fish.all().size():
		Game.say("Pip", "That's all of them. Every fish there is, Jax. The tank's a party.")

func _plop(big: float) -> void:
	var c: Color = SPOTS[world][4]
	FX.ring(_float.global_position * Vector3(1, 0, 1) + Vector3(0, _where.y + 0.04, 0), c.lightened(0.5), 0.9 * big + 0.3, 0.45)
	FX.sparks(_float.global_position + Vector3.UP * 0.05, c.lightened(0.45), int(5 * big), 2.4)

func _bend(much: float, quick: float) -> void:
	for k in range(1, 6):
		var j := _rod.find_child("Joint%d" % k, true, false) as Node3D
		j.rotation.x = lerpf(j.rotation.x, -much * 0.42, clampf(quick, 0.0, 1.0))

func _draw_line() -> void:
	if not _string.visible:
		return
	var a := _tip.global_position
	var b := _float.global_position + Vector3.UP * 0.28
	var d := b - a
	if d.length() < 0.05:
		return
	_string.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length(), 1)), (a + b) * 0.5)

# ------------------------------------------------------------------ what it says on the screen
func _make_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 6
	add_child(_ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)
	_words = UI.label("", 30, UI.CREAM)
	_words.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_words.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_words.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_words.offset_bottom = -196.0
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.add_theme_constant_override("outline_size", 8)
	_words.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.1, 0.9))
	root.add_child(_words)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 12, Vector2(18, 12)))
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -92.0
	root.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	for g in [["LINE IN", UI.CYAN], ["STRAIN", UI.GREEN]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		box.add_child(row)
		var l := UI.label(g[0], 16, UI.MUTED)
		l.custom_minimum_size = Vector2(78, 0)
		row.add_child(l)
		var back := ColorRect.new()
		back.color = Color(0, 0, 0, 0.45)
		back.custom_minimum_size = Vector2(300, 18)
		row.add_child(back)
		var bar := ColorRect.new()
		bar.color = g[1]
		bar.position = Vector2(2, 2)
		bar.size = Vector2(0, 14)
		back.add_child(bar)
		_bars.append(bar)
	var foot := UI.label("Hold  %s  to reel        %s  to pack up" % [UI.key("interact"), UI.key("dodge")], 15, UI.MUTED)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(foot)

func _say(s: String, loud := false) -> void:
	_words.text = s
	_words.add_theme_color_override("font_color", UI.GOLD if loud else UI.CREAM)
