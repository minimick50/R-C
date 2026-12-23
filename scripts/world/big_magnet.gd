class_name BigMagnet
extends Pastime
## Hedda's yard on Kaldra: a crane with a magnet on it, a heap of scrap and three skips. Drive the crane from the cab, pick each
## piece up, let it go over the right skip, and have the lot sorted before the whistle.

const SPOT := Vector2(126, 104)
const KINDS := [["COPPER", Color(0.95, 0.5, 0.3)], ["IRON", Color(0.6, 0.68, 0.78)], ["BRASS", Color(1.0, 0.8, 0.3)]]
const EACH := 4
const LIMIT := 120.0
const HALF := Vector2(11.5, 7.6)
const SKIPS := [Vector3(-7.0, 0, 5.4), Vector3(0, 0, 5.4), Vector3(7.0, 0, 5.4)]
const SKIP := Vector2(2.0, 1.5)
const HANG := 6.2
const GRIP := 1.45

var left := 0.0
var sorted := 0
var pieces: Array = []           # {"kind", "node", "state", "fall", "home"}
var at := Vector2(0, -1.0)       # the trolley, across and along
var held := {}
var _v := Vector2.ZERO
var _swing := Vector2.ZERO
var _sway := Vector2.ZERO
var _drop := 0.0                 # how far down the magnet is
var _going := 0                  # 1 on its way down, -1 on its way up
var _bridge: Node3D
var _trolley: Node3D
var _magnet: Node3D
var _cable: MeshInstance3D
var _glow: MeshInstance3D
var _cam: Camera3D
var _cab := Vector3(0, 3.0, -9.6)
var _was := false
var _hum := 0.0

static func add_to(scene: Node3D) -> void:
	var m := BigMagnet.new()
	m.name = "BigMagnet"
	m.w = scene
	scene.add_child(m)

func _ready() -> void:
	var top := -99.0
	for x in range(-12, 13, 3):
		for z in range(-9, 10, 3):
			top = maxf(top, Foundry.height_at(SPOT.x + x, SPOT.y + z))
	position = Vector3(SPOT.x, top + 0.06, SPOT.y)
	for x in [-7.0, 0.0, 7.0]:
		StarFloor.keep_clear(self, SPOT + Vector2(x, 0), 10.5)
	_yard()
	_crane()
	_cabin()
	_scrap()

func _steel(k: float) -> Material:
	return Build.mat(Color(k, k * 0.98, k * 0.96), 0.55, 0.45, 0.0, "plates")

func _yard() -> void:
	var yellow := Build.mat(Color(0.95, 0.7, 0.16), 0.6, 0.1, 0.0, "paint")
	Build.solid_box(self, Vector3(HALF.x * 2 + 3.0, 4.0, HALF.y * 2 + 3.6), Build.mat(Color(0.46, 0.4, 0.36), 0.9, 0.0, 0.0, "stone"), Vector3(0, -2.02, 0))
	Build.box(self, Vector3(HALF.x * 2, 0.06, HALF.y * 2), _steel(0.4), Vector3(0, 0.0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in [-1, 1]:
		Build.box(self, Vector3(HALF.x * 2, 0.05, 0.22), yellow, Vector3(0, 0.03, s * (HALF.y - 0.2)))
		Build.box(self, Vector3(0.22, 0.05, HALF.y * 2), yellow, Vector3(s * (HALF.x - 0.2), 0.03, 0))
	for i in 3:
		var c: Color = KINDS[i][1]
		var p: Vector3 = SKIPS[i]
		var paint := Build.mat(c.darkened(0.15), 0.5, 0.15, 0.0, "paint")
		var body := StaticBody3D.new()
		add_child(body)
		body.position = p
		for g in [[Vector3(SKIP.x * 2 + 0.3, 1.5, 0.18), Vector3(0, 0.75, SKIP.y)],
				[Vector3(SKIP.x * 2 + 0.3, 1.5, 0.18), Vector3(0, 0.75, -SKIP.y)],
				[Vector3(0.18, 1.5, SKIP.y * 2), Vector3(SKIP.x, 0.75, 0)], [Vector3(0.18, 1.5, SKIP.y * 2), Vector3(-SKIP.x, 0.75, 0)]]:
			Build.box(body, g[0], paint, g[1])
			Build.collider_box(body, g[0], g[1])
		Build.box(body, Vector3(SKIP.x * 2, 0.1, SKIP.y * 2), Foundry.m_dark(), Vector3(0, 0.12, 0))
		for x in [-1.3, 0.0, 1.3]:
			for z in [-1, 1]:
				Build.box(body, Vector3(0.16, 1.5, 0.12), paint, Vector3(x, 0.75, z * (SKIP.y + 0.12)))
		for z in [-1, 1]:
			Build.box(body, Vector3(SKIP.x * 2 + 0.5, 0.14, 0.34), Build.glow(c, 0.7),
				Vector3(0, 1.54, z * SKIP.y)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := Build.label(body, KINDS[i][0], Vector3(0, 0.8, -SKIP.y - 0.2), Color(0.12, 0.1, 0.1), 120, false)
		l.rotation.y = PI
		l.outline_size = 0
		var sign_ := Build.label(body, KINDS[i][0], Vector3(0, 3.0, SKIP.y + 0.6), c.lightened(0.25), 150, false)
		sign_.rotation.y = PI
	# What becomes of it
	for g in [[-10.0, 12.2, 170.0], [9.0, 12.6, 200.0]]:
		var p := Vector3(g[0], 0, g[1])
		p.y = Foundry.height_at(SPOT.x + p.x, SPOT.y + p.z) - position.y - 0.2
		Structures.stand(self, "outlands/smelter", p, Vector3(6.0, 9.0, 6.0), 0.95, {}, g[2])
		Cottage._smoke(self, p + Vector3(0, 11.0, 0))
		Build.light(self, p + Vector3(0, 3.0, -4.5), Color(1.0, 0.5, 0.2), 2.4, 11.0)
	for g in [["outlands/ore_cart", -13.6, -2.0, 0.0, 1.0, Vector3(1.8, 1.9, 3.0)],
			["outlands/ore_cart", -13.6, 2.2, 8.0, 1.0, Vector3(1.8, 1.9, 3.0)],
			["dress/pipe_stack", 14.4, -4.0, 80.0, 1.2, Vector3(3.0, 1.7, 4.0)],
			["dress/generator", -7.6, -8.6, 90.0, 1.3, Vector3(2.2, 1.5, 1.3)]]:
		var y := 0.0 if absf(g[1]) < 13.0 else Foundry.height_at(SPOT.x + g[1], SPOT.y + g[2]) - position.y
		Structures.stand(self, g[0], Vector3(g[1], y, g[2]), g[5], g[4], {}, g[3])

func _crane() -> void:
	var paint := Build.mat(Color(0.92, 0.6, 0.14), 0.5, 0.2, 0.0, "paint")
	var dark := Foundry.m_dark()
	var high := 9.4
	for x in [-12.4, 0.0, 12.4]:
		for z in [-1, 1]:
			if x == 0.0 and z < 0:
				continue             # it would stand in front of the cab
			var leg := StaticBody3D.new()
			add_child(leg)
			leg.position = Vector3(x, 0, z * (HALF.y + 1.0))
			Build.box(leg, Vector3(0.55, high + 1.6, 0.55), paint, Vector3(0, high * 0.5 - 0.8, 0))
			Build.collider_box(leg, Vector3(0.6, high, 0.6), Vector3(0, high * 0.5, 0))
			Build.box(leg, Vector3(1.0, 0.4, 1.0), dark, Vector3(0, 0.15, 0))
			for s in [-1, 1]:
				if absf(x + s * 2.0) < 12.5:
					Build.box(leg, Vector3(0.24, 3.0, 0.24), paint, Vector3(s * 0.95, high - 1.1, 0), Vector3(0, 0, s * 40.0))
	for z in [-1, 1]:
		Build.box(self, Vector3(25.8, 0.6, 0.42), paint, Vector3(0, high, z * (HALF.y + 1.0)))
		Build.box(self, Vector3(25.8, 0.12, 0.2), dark, Vector3(0, high + 0.36, z * (HALF.y + 1.0)))
	_bridge = Build.pivot(self, Vector3(0, high + 0.75, 0))
	for s in [-1, 1]:
		Build.box(_bridge, Vector3(0.34, 0.6, HALF.y * 2 + 3.0), paint, Vector3(s * 0.8, 0, 0))
		Build.box(_bridge, Vector3(2.5, 0.5, 0.8), dark, Vector3(0, -0.1, s * (HALF.y + 1.0)))
	for k in 7:
		Build.box(_bridge, Vector3(1.4, 0.14, 0.14), paint, Vector3(0, 0.1, (k - 3) * 2.3))
	_trolley = Build.pivot(_bridge, Vector3(0, 0.5, 0))
	Build.box(_trolley, Vector3(2.1, 0.5, 1.5), _steel(0.6), Vector3.ZERO)
	Build.cyl(_trolley, 0.42, 1.3, dark, Vector3(0, 0.42, 0), Vector3(0, 0, 90), -1.0, 18)
	Build.sphere(_trolley, 0.13, Build.glow(Color(1.0, 0.5, 0.2), 3.0), Vector3(0.85, 0.4, 0.55), Vector3.ONE,
		10).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_magnet = Build.pivot(self)
	Build.cyl(_magnet, 1.15, 0.42, Build.mat(Color(0.75, 0.2, 0.16), 0.45, 0.25, 0.0, "paint"), Vector3(0, 0.3, 0), Vector3.ZERO, 1.0, 28)
	Build.cyl(_magnet, 1.08, 0.16, _steel(0.7), Vector3(0, 0.04, 0), Vector3.ZERO, -1.0, 28)
	Build.cyl(_magnet, 0.34, 0.4, dark, Vector3(0, 0.66, 0), Vector3.ZERO, 0.2, 16)
	_glow = Build.torus(_magnet, 0.66, 0.86, Build.glow(Color(0.5, 0.85, 1.0), 2.6), Vector3(0, -0.04, 0))
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.visible = false
	for k in 3:
		var a := k * TAU / 3.0
		var from := Vector3(sin(a) * 0.8, 0.5, cos(a) * 0.8)
		var to := Vector3(0, 1.5, 0)
		Build.cyl(_magnet, 0.03, from.distance_to(to), dark, (from + to) * 0.5, Vector3.ZERO, -1.0,
			6).basis = Basis(Quaternion(Vector3.UP, (to - from).normalized()))
	_cable = Build.cyl(self, 0.05, 1.0, dark, Vector3.ZERO, Vector3.ZERO, -1.0, 8)
	_hang()

func _cabin() -> void:
	var paint := Build.mat(Color(0.92, 0.6, 0.14), 0.5, 0.2, 0.0, "paint")
	var wood := Build.mat(Color(0.5, 0.38, 0.28), 0.85, 0.0, 0.0, "planks")
	Build.solid_box(self, Vector3(3.4, 0.2, 2.6), _steel(0.5), _cab + Vector3(0, -0.1, 0))
	for x in [-1.55, 1.55]:
		for z in [-1.15, 1.15]:
			Build.box(self, Vector3(0.22, _cab.y + 2.0, 0.22), paint, Vector3(x, (_cab.y - 2.0) * 0.5 - 0.1, _cab.z + z))
			Build.box(self, Vector3(0.1, 2.5, 0.1), paint, _cab + Vector3(x, 1.25, z))
	Build.box(self, Vector3(3.9, 0.12, 3.1), Build.mat(Color(0.72, 0.24, 0.18), 0.7, 0.1, 0.0, "corrugated"), _cab + Vector3(0, 2.55, 0), Vector3(6, 0, 0))
	for z in [-1.2, 1.2]:
		Build.box(self, Vector3(3.2, 0.08, 0.08), paint, _cab + Vector3(0, 0.95, z))
	Build.box(self, Vector3(0.08, 0.08, 2.4), paint, _cab + Vector3(-1.6, 0.95, 0))
	# Steps up, wide enough to take at a run
	var n := 13
	var run := 5.6
	for k in n:
		Build.box(self, Vector3(run / n + 0.12, 0.12, 1.5), wood, Vector3(1.7 + (n - k - 0.5) * run / n, (k + 1) * _cab.y / n - 0.1, _cab.z))
	var slope := StaticBody3D.new()
	add_child(slope)
	var tilt := atan2(_cab.y + 0.3, run)
	Build.collider_box(slope, Vector3(Vector2(run, _cab.y + 0.3).length() + 0.2, 0.2, 1.6),
		Vector3(1.7 + run * 0.5, (_cab.y - 0.3) * 0.5 - 0.1, _cab.z), Vector3(0, 0, -rad_to_deg(tilt)))
	for z in [-0.78, 0.78]:
		Build.box(self, Vector3(Vector2(run, _cab.y).length(), 0.2, 0.08), paint, Vector3(1.7 + run * 0.5, _cab.y * 0.5 - 0.12, _cab.z + z),
			Vector3(0, 0, -rad_to_deg(atan2(_cab.y, run))))
	var desk := Build.solid_box(self, Vector3(1.5, 0.9, 0.5), _steel(0.45), _cab + Vector3(0, 0.45, 0.85))
	for k in 3:
		var lever := Build.pivot(desk, Vector3((k - 1) * 0.42, 0.45, 0), Vector3(-18 + k * 16, 0, 0))
		Build.cyl(lever, 0.025, 0.42, Foundry.m_dark(), Vector3(0, 0.2, 0), Vector3.ZERO, -1.0, 8)
		Build.sphere(lever, 0.07, Build.mat([Color(0.85, 0.2, 0.16), Color(0.2, 0.5, 0.8), Color(0.95, 0.75, 0.2)][k], 0.35),
			Vector3(0, 0.43, 0), Vector3.ONE, 12)
	Cottage.board(self, "HEDDA'S YARD", _cab + Vector3(0, 3.05, -1.5), Color(0.24, 0.16, 0.12), "metal", Color(1.0, 0.8, 0.4), 4.2)
	var b := get_child(get_child_count() - 1) as Node3D
	b.rotation.y = PI
	b.position = _cab + Vector3(0, 3.05, -1.62)
	Build.light(self, _cab + Vector3(0, 2.2, 0), Color(1.0, 0.8, 0.5), 1.6, 7.0)
	Interactable.create(self, _cab + Vector3(0, 1.0, 0.2), "Work the big magnet", start, 2.0, func(): return not busy and Game.job_title == "")
	var hp := Vector3(8.8, 0, -12.2)
	hp.y = Foundry.height_at(SPOT.x + hp.x, SPOT.y + hp.z) - position.y
	NPC.create(self, "hedda", "Hedda", "Scrap, sole proprietor", hp, 200.0,
		{"skin": Color(0.62, 0.44, 0.34), "hair": Color(0.5, 0.2, 0.12), "hair_style": "bun", "hat": "goggles", "outfit": "vest",
		"top": Color(0.4, 0.34, 0.3), "top2": Color(0.9, 0.6, 0.2), "accent": Color(0.9, 0.6, 0.2), "pants": Color(0.28, 0.28, 0.32),
		"build": "stout"}, _talk)

func _talk() -> void:
	var t := best("magnet")
	if t == 0.0 and not won("magnet"):
		w._talk([["Hedda", "That's the biggest magnet on Kaldra, that is. It once took the buttons off a man in Anvilhome."],
			["Hedda", "Copper, iron, brass. Three skips. Put the right bits in the right skips and I'll pay you for it."],
			["Hedda", "She swings. Let her settle before you drop. And if you're wearing anything sentimental, take it off."]])
	elif not won("magnet"):
		w._talk([["Hedda", "Not bad! But I want the LOT, and before the whistle. Up you go. Cab's open."]])
	else:
		w._talk([["Hedda", ["%s! I've had grown cranes that couldn't do that." % _time(t),
			"Your best's %s. Mine's better, but I'm not telling you." % _time(t),
			"Go on, have another go. There's always more scrap. That's the thing about scrap."][randi() % 3]]])

static func _time(t: float) -> String:
	return "%.1f seconds" % t

func _scrap() -> void:
	for p in pieces:
		(p["node"] as Node3D).queue_free()
	pieces.clear()
	held = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 if not busy else randi()
	var spots: Array[Vector2] = []
	for i in EACH * 3:
		var q := Vector2.ZERO
		for k in 60:
			q = Vector2(rng.randf_range(-9.6, 9.6), rng.randf_range(-5.8, 2.3))
			if spots.all(func(o): return o.distance_to(q) > 2.3):
				break
		spots.append(q)
		var n := _piece(i % 3)
		n.position = Vector3(q.x, 0.05, q.y)
		n.rotation.y = rng.randf() * TAU
		pieces.append({"kind": i % 3, "node": n, "state": "heap", "fall": 0.0, "home": q})

func _piece(kind: int) -> Node3D:
	var n := Build.pivot(self)
	match kind:
		0:
			var m := Build.mat(Color(0.93, 0.48, 0.28), 0.32, 0.75)
			for k in 4:
				Build.torus(n, 0.3, 0.52, m, Vector3(0, 0.14 + k * 0.19, 0))
			Build.cyl(n, 0.2, 0.95, Foundry.m_dark(), Vector3(0, 0.46, 0), Vector3.ZERO, -1.0, 12)
		1:
			var m := Build.mat(Color(0.56, 0.62, 0.7), 0.4, 0.65)
			Build.cyl(n, 0.56, 0.42, m, Vector3(0, 0.26, 0), Vector3.ZERO, -1.0, 20)
			for k in 8:
				var a := k * TAU / 8.0
				Build.box(n, Vector3(0.24, 0.4, 0.28), m, Vector3(sin(a) * 0.64, 0.26, cos(a) * 0.64), Vector3(0, rad_to_deg(a), 0))
			Build.cyl(n, 0.2, 0.5, Foundry.m_dark(), Vector3(0, 0.27, 0), Vector3.ZERO, -1.0, 12)
		2:
			var m := Build.mat(Color(0.98, 0.76, 0.26), 0.28, 0.8)
			for g in [[-0.3, 0.2, 0.0], [0.3, 0.2, 0.0], [0.0, 0.66, 0.0]]:
				Build.cyl(n, 0.22, 1.5, m, Vector3(g[0], g[1], 0), Vector3(90, 0, 0), -1.0, 16)
				for z in [-1, 1]:
					Build.torus(n, 0.17, 0.29, m, Vector3(g[0], g[1], z * 0.72), Vector3(90, 0, 0))
	return n

# ------------------------------------------------------------------ working it
func start() -> void:
	busy = true
	left = LIMIT
	sorted = 0
	at = Vector2(0, -1.0)
	_v = Vector2.ZERO
	_swing = Vector2.ZERO
	_sway = Vector2.ZERO
	_drop = 0.0
	_going = 0
	_was = true
	_scrap()
	hold_still()
	him().global_position = to_global(_cab + Vector3(0, 0.05, 0.05))
	him().velocity = Vector3.ZERO
	him()._facing = global_rotation.y
	him().model.rotation.y = him()._facing
	hud("Move the crane with the move keys     %s  drop and lift     %s  stop" % [UI.key("interact"), UI.key("dodge")])
	say("Right bits, right skips!", UI.GOLD, 2.0)
	if _cam == null:
		_cam = Camera3D.new()
		add_child(_cam)
		_cam.fov = 74.0
	_cam.look_at_from_position(to_global(Vector3(0, 8.7, -8.0)), to_global(Vector3(0, 0.0, 0.6)))
	_cam.current = true

func stop(why := "") -> void:
	if not busy:
		return
	busy = false
	hud_off()
	_glow.visible = false
	him().camera.current = true
	if not held.is_empty():
		held["state"] = "fall"
		held = {}
	if why != "":
		Game.notify.emit(why, UI.CREAM)

func _hang() -> void:
	var top := Vector3(at.x, 9.9, at.y)
	_bridge.position.x = at.x
	_trolley.position.z = at.y
	var lean := Vector3(_swing.x, 0, _swing.y) * (0.35 + 0.65 * (HANG - _drop) / HANG)
	_magnet.position = Vector3(at.x, HANG - _drop, at.y) + lean
	_magnet.rotation = Vector3(_swing.y * 0.12, 0, -_swing.x * 0.12)
	var end := _magnet.position + _magnet.basis.y * 1.5
	var d := top - end
	_cable.position = (top + end) * 0.5
	_cable.basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length(), 1))

func _physics_process(delta: float) -> void:
	_falling(delta)
	if not busy:
		return
	if him().dead or him().global_position.distance_to(to_global(_cab)) > 4.0:
		stop()
		return
	hold_still()
	_fade_words(delta)
	left -= delta
	clock("%d     %d / %d" % [int(ceil(maxf(left, 0.0))), sorted, pieces.size()], UI.RED if left < 10.0 else UI.CREAM)
	if left <= 0.0:
		var pay := sorted * 10
		Game.add_credits(pay)
		stop("Time! %d of %d sorted.  +%d credits" % [sorted, pieces.size(), pay])
		return
	if Input.is_action_just_pressed("dodge"):
		stop()
		return
	# He looks along +Z of the yard, so left on the stick is +X
	var push := Vector2(Input.get_axis("move_right", "move_left"), Input.get_axis("move_back", "move_forward"))
	if push.length() > 1.0:
		push = push.normalized()
	var before := _v
	_v = _v.move_toward(push * (8.6 if _going == 0 else 4.0), delta * (17.0 if push.length() > 0.1 else 13.0))
	at += _v * delta
	at.x = clampf(at.x, -10.6, 10.6)
	at.y = clampf(at.y, -6.4, 6.6)
	_sway += (-_swing * 22.0 - _sway * 2.4 - (_v - before) / delta * 0.16) * delta
	_swing += _sway * delta
	_hum -= delta
	if _v.length() > 2.0 and _hum <= 0.0:
		_hum = 0.5
		Sfx.play_at("mach_door_hydraulic", _magnet.global_position, -20.0, 1.5)
	var press := Input.is_action_pressed("interact") or Input.is_action_pressed("jump")
	if press and not _was and _going == 0:
		if held.is_empty():
			_going = 1
			_glow.visible = true
		else:
			_let_go()
	_was = press
	if _going == 1:
		_drop = minf(_drop + 11.0 * delta, HANG - 0.95)
		if _drop >= HANG - 0.96:
			_grab()
			_going = -1
	elif _going == -1:
		_drop = maxf(_drop - 9.5 * delta, 0.0)
		if _drop <= 0.0:
			_going = 0
	_hang()
	if not held.is_empty():
		var n: Node3D = held["node"]
		n.global_transform = _magnet.global_transform * Transform3D(Basis(Vector3.UP, 0.6), Vector3(0, -0.95, 0))

func _grab() -> void:
	var under := Vector2(_magnet.position.x, _magnet.position.z)
	var best_ := {}
	var gap := GRIP
	for p in pieces:
		if p["state"] != "heap":
			continue
		var n: Node3D = p["node"]
		var d := Vector2(n.position.x, n.position.z).distance_to(under)
		if d < gap:
			gap = d
			best_ = p
	if best_.is_empty():
		_glow.visible = false
		Sfx.play_at("ui", _magnet.global_position, -4.0, 0.7)
		return
	held = best_
	held["state"] = "held"
	Sfx.play_at("clang", _magnet.global_position, -2.0, 1.2)
	FX.sparks(_magnet.global_position, Color(0.6, 0.9, 1.0), 8, 3.0)
	say("%s!" % KINDS[held["kind"]][0], KINDS[held["kind"]][1])

func _let_go() -> void:
	held["state"] = "fall"
	held["fall"] = 0.0
	held = {}
	_glow.visible = false
	say("")
	Sfx.play_at("ui", _magnet.global_position, -6.0, 1.3)

func _falling(delta: float) -> void:
	for p in pieces:
		if p["state"] != "fall":
			continue
		var n: Node3D = p["node"]
		p["fall"] = float(p["fall"]) + 22.0 * delta
		n.position.y -= float(p["fall"]) * delta
		for i in 3:
			var s: Vector3 = SKIPS[i]
			if absf(n.position.x - s.x) < SKIP.x + 0.25 and absf(n.position.z - s.z) < SKIP.y + 0.25 and n.position.y < 1.25:
				_in_skip(p, i)
				break
		if p["state"] == "fall" and n.position.y <= 0.05:
			n.position.y = 0.05
			n.rotation = Vector3(0, n.rotation.y, 0)
			p["state"] = "heap"
			Sfx.play_at("clang", n.global_position, -8.0, 0.8)
			FX.dust(n.global_position, 4, 0.5, Color(0.6, 0.5, 0.42, 0.5))

func _in_skip(p: Dictionary, i: int) -> void:
	var n: Node3D = p["node"]
	if p["kind"] == i:
		p["state"] = "done"
		sorted += 1
		n.position.x = clampf(n.position.x, SKIPS[i].x - 1.1, SKIPS[i].x + 1.1)
		n.position.z = clampf(n.position.z, SKIPS[i].z - 0.6, SKIPS[i].z + 0.6)
		n.position.y = 0.25 + 0.18 * (sorted % 3)
		Sfx.play_at("clang", n.global_position, 0.0, 0.7 + 0.06 * sorted)
		FX.sparks(n.global_position + Vector3.UP, KINDS[i][1], 14, 5.0)
		if busy:
			say("Good!", UI.GREEN, 0.8)
			if sorted >= pieces.size():
				_done()
		return
	p["state"] = "back"
	if busy:
		left -= 4.0
		say("Wrong skip!  -4 seconds", UI.RED, 1.4)
	Sfx.play_at("hurt", n.global_position, -6.0, 0.7)
	var home: Vector2 = p["home"]
	var t := n.create_tween()
	t.tween_property(n, "position", (n.position + Vector3(home.x, 0, home.y)) * 0.5 + Vector3.UP * 4.0, 0.35).set_ease(Tween.EASE_OUT)
	t.tween_property(n, "position", Vector3(home.x, 0.05, home.y), 0.35).set_ease(Tween.EASE_IN)
	t.tween_callback(func(): p["state"] = "heap")

func _done() -> void:
	var took := LIMIT - left
	var record := keep("magnet", snappedf(took, 0.1), true)
	var first := prize("magnet", 380, 90)
	stop("All of it, in %s!%s  +%d credits" % [_time(took), "  Your best yet!" if record and not first else "", 380 if first else 90])
	if first:
		w._talk([["Hedda", "Every last bit! And nobody's lost a button. Here. You've earned it."],
			["Pip", "I stayed VERY far away from that magnet, Jax. I want you to know that was a strategy."]])
