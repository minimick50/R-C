class_name WhackABoard
extends Pastime
## Whack-a-Board, on the lawn past Jubilee's practice rail. Seven barrels, and out of them pop the directors of the Krell Board, in papier mache. Hit
## them with the wrench. The one in the gold hat is worth three and does not hang about. The one with wings is Pip. Do not hit Pip.

const SPOT := Vector2(-62, 143)
const R := 6.4
const LIMIT := 45.0
const WANT := 30
const REACH := 2.5

var left := 0.0
var points := 0
var hits := 0
var holes: Array = []            # {"at", "neck", "dolls", "kind", "t", "stay", "state", "bent"}
var _c := Vector3.ZERO
var _next := 0.0
var _swing := -1.0

static func add_to(scene: Node3D) -> void:
	var g := WhackABoard.new()
	g.name = "WhackABoard"
	g.w = scene
	scene.add_child(g)

func _ready() -> void:
	_c = Fairground.point(SPOT.x, SPOT.y)
	StarFloor.arena(self, _c + Vector3.UP * 0.02, R, Build.mat(Fairground.STRIPE_B, 0.6, 0.0, 0.0, "planks"),
		Build.mat(Fairground.STRIPE_A, 0.5, 0.0, 0.0, "planks"), Fairground.m_gold(), Color(1.0, 0.9, 0.6),
		{"motif": "petals", "inner": 1.2, "bands": 2.2, "salt": 8})
	StarFloor.keep_clear(self, SPOT, R + 1.5)
	var body := StaticBody3D.new()
	add_child(body)
	for k in 7:
		var a := k * TAU / 6.0 + 0.3
		var at := _c + (Vector3.ZERO if k == 6 else Vector3(sin(a), 0, cos(a)) * 3.9)
		var staves := Build.mat(Fairground.TINTS[k % 5], 0.6, 0.0, 0.0, "planks")
		# A barrel sawn in half, open at the top
		for j in 14:
			var b := j * TAU / 14.0
			Build.box(self, Vector3(0.3, 0.72, 0.09), staves, at + Vector3(sin(b) * 0.62, 0.36, cos(b) * 0.62), Vector3(0, rad_to_deg(b), 0))
		for y in [0.12, 0.6]:
			Build.torus(self, 0.62, 0.72, Fairground.m_gold(), at + Vector3(0, y, 0)).scale.y = 0.7
		Build.cyl(self, 0.6, 0.02, Build.mat(Color(0.05, 0.05, 0.09), 0.9), at + Vector3(0, 0.5, 0), Vector3.ZERO, -1.0, 20)
		Build.collider_cyl(body, 0.7, 1.4, at + Vector3(0, 0.0, 0))
		var neck := Build.pivot(self, at + Vector3(0, -0.6, 0))
		var spring := Build.mat(Color(0.75, 0.78, 0.82), 0.3, 0.8)
		for j in 6:
			Build.torus(neck, 0.13, 0.19, spring, Vector3(0, 0.1 + j * 0.1, 0)).scale.y = 0.6
		var dolls := [_director(neck, k, false), _director(neck, k, true), _pip(neck)]
		for d in dolls:
			d.visible = false
		holes.append({"at": at, "neck": neck, "dolls": dolls, "kind": 0, "t": 0.0, "stay": 1.0, "state": "", "bent": 0.0})
	# The booth, and lights from pole to pole
	var out := (SPOT - Fairground.GATE).normalized()
	var o := Vector3(out.x, 0, out.y)
	var yaw := rad_to_deg(atan2(-o.x, -o.z))
	var back := _c + o * (R + 2.0)
	back.y = Fairground.height_at(back.x, back.z)
	var booth := StaticBody3D.new()
	booth.add_to_group("house")
	add_child(booth)
	booth.position = back
	booth.rotation_degrees.y = yaw
	Build.box(booth, Vector3(6.6, 3.0, 0.2), Fairground.m_navy(), Vector3(0, 1.6, -0.9))
	Build.collider_box(booth, Vector3(6.6, 4.0, 2.2), Vector3(0, 2.0, 0))
	for x in [-3.3, 3.3]:
		Build.box(booth, Vector3(0.22, 3.3, 2.0), Fairground.m_red(), Vector3(x, 1.65, 0))
	Build.box(booth, Vector3(6.4, 1.05, 0.5), Fairground.m_red(), Vector3(0, 0.55, 0.7))
	Build.box(booth, Vector3(6.8, 0.1, 0.7), Fairground.m_gold(), Vector3(0, 1.12, 0.7))
	for k in 9:
		Build.box(booth, Vector3(0.78, 0.07, 2.7), Fairground.m_red() if k % 2 == 0 else Fairground.m_white(),
			Vector3(-3.1 + k * 0.775, 3.42, 0.2), Vector3(14, 0, 0))
	for k in 5:
		Models.place(booth, "fair/bear", Vector3(-2.4 + k * 1.2, 1.18, 0.1), 0.0, 0.62, {"fur": Fairground.TINTS[k]})
	Fairground.sign_board(self, back + Vector3(0, 4.7, 0) - o * 0.9, yaw, "WHACK-A-BOARD", 7.6, Color(1.0, 0.8, 0.4))
	Build.light(self, back - o * 1.6 + Vector3(0, 3.0, 0), Color(1.0, 0.85, 0.6), 2.2, 10.0)
	var tops := []
	for k in 7:
		var a := atan2(o.x, o.z) + PI / 5.0 + k * (TAU - TAU / 5.0) / 6.0
		var p := _c + Vector3(sin(a), 0, cos(a)) * (R + 0.7)
		p.y = Fairground.height_at(p.x, p.z)
		Build.cyl(self, 0.07, 3.6, Fairground.m_white(), p + Vector3(0, 1.8, 0), Vector3.ZERO, 0.05, 8)
		Build.sphere(self, 0.14, Fairground.m_gold(), p + Vector3(0, 3.65, 0), Vector3.ONE, 12)
		Build.collider_cyl(body, 0.15, 3.0, p + Vector3(0, 1.5, 0))
		tops.append(p + Vector3(0, 3.5, 0))
	var strings := []
	for k in tops.size() - 1:
		strings.append([tops[k], tops[k + 1]])
	Fairground.string_lights(self, strings)
	var side := o.cross(Vector3.UP)
	var stand := _c + o * (R - 0.6) + side * 4.9
	stand.y = Fairground.height_at(stand.x, stand.z)
	NPC.create(self, "bo", "Barnaby Bo", "Papier mache, mostly", stand, yaw,
		{"skin": Color(0.9, 0.72, 0.6), "hair": Color(0.3, 0.2, 0.16), "hair_style": "short", "hat": "cap", "outfit": "vest",
		"top": Fairground.STRIPE_A, "top2": Fairground.STRIPE_B, "accent": Color(0.94, 0.7, 0.28), "pants": Color(0.14, 0.16, 0.34),
		"build": "stout", "tash": true}, _talk)

func _director(neck: Node3D, k: int, chair: bool) -> Node3D:
	var n := Build.pivot(neck, Vector3(0, 1.05, 0))
	var skin := Build.mat([Color(0.95, 0.74, 0.62), Color(0.7, 0.5, 0.4), Color(0.98, 0.82, 0.72), Color(0.55, 0.4, 0.32)][k % 4], 0.75, 0.0, 0.0, "canvas")
	var suit := Build.mat(Color(0.95, 0.72, 0.15), 0.6, 0.0, 0.0, "cloth")
	var ink := Build.mat(Color(0.09, 0.09, 0.12), 0.7)
	Build.cyl(n, 0.36, 0.4, suit, Vector3(0, -0.42, 0), Vector3.ZERO, 0.24, 14)
	Build.prism(n, Vector3(0.12, 0.3, 0.05), Build.mat(Color(0.8, 0.16, 0.2), 0.7), Vector3(0, -0.4, 0.31), Vector3(168, 0, 0))
	Build.sphere(n, 0.42, skin, Vector3.ZERO, Vector3(1.0, 1.05, 0.95), 20)
	Build.sphere(n, 0.12, skin, Vector3(0, -0.02, 0.42), Vector3(1, 1.1, 1.2), 12)
	for s in [-1, 1]:
		Build.sphere(n, 0.09, Build.mat(Color(1, 1, 1), 0.3), Vector3(s * 0.16, 0.12, 0.35), Vector3(1, 1.2, 0.5), 12)
		Build.sphere(n, 0.045, ink, Vector3(s * 0.15, 0.11, 0.4), Vector3.ONE, 8)
		Build.box(n, Vector3(0.18, 0.045, 0.06), ink, Vector3(s * 0.16, 0.25, 0.37), Vector3(0, 0, s * 20))
		Build.sphere(n, 0.13, ink, Vector3(s * 0.13, -0.15, 0.39), Vector3(1.1, 0.42, 0.5), 10)
	var hat := Build.mat(Color(1.0, 0.8, 0.3), 0.25, 0.7) if chair else ink
	Build.cyl(n, 0.5, 0.05, hat, Vector3(0, 0.33, 0), Vector3(-6, 0, 0), -1.0, 22)
	Build.cyl(n, 0.31, 0.44, hat, Vector3(0, 0.55, -0.02), Vector3(-6, 0, 0), 0.34, 22)
	Build.cyl(n, 0.325, 0.09, Build.mat(Color(0.8, 0.16, 0.2), 0.6), Vector3(0, 0.39, -0.01), Vector3(-6, 0, 0), -1.0, 22)
	if chair:
		Build.torus(n, 0.09, 0.115, hat, Vector3(0.16, 0.12, 0.41), Vector3(90, 0, 0))
	return n

func _pip(neck: Node3D) -> Node3D:
	var n := Build.pivot(neck, Vector3(0, 1.05, 0))
	var ivory := Build.mat(Color(0.93, 0.88, 0.76), 0.5)
	var brass := Build.mat(Color(0.86, 0.6, 0.28), 0.35, 0.7)
	Build.sphere(n, 0.4, ivory, Vector3.ZERO, Vector3(1.05, 0.95, 0.95), 20)
	Build.torus(n, 0.19, 0.27, brass, Vector3(0, 0.02, 0.33), Vector3(90, 0, 0))
	Build.sphere(n, 0.2, Build.glow(Color(0.35, 0.9, 1.0), 2.4), Vector3(0, 0.02, 0.29), Vector3(1, 1, 0.5), 16)
	Build.cyl(n, 0.2, 0.3, brass, Vector3(0, -0.42, 0), Vector3.ZERO, 0.14, 12)
	Build.cyl(n, 0.02, 0.3, brass, Vector3(0, 0.5, 0), Vector3.ZERO, -1.0, 6)
	Build.sphere(n, 0.06, Build.glow(Color(1.0, 0.6, 0.25), 2.4), Vector3(0, 0.67, 0), Vector3.ONE, 10)
	for s in [-1, 1]:
		var wing := Build.pivot(n, Vector3(s * 0.34, -0.1, -0.1), Vector3(0, 0, s * 20))
		for j in 3:
			Build.prism(wing, Vector3(0.24, 0.62 - j * 0.12, 0.03), Build.mat(Color(0.97, 0.5, 0.16), 0.7, 0.0, 0.0, "cloth"),
				Vector3(s * (0.16 + j * 0.17), 0.14 - j * 0.09, 0), Vector3(0, 0, -s * (30 + j * 26)))
	return n

func _talk() -> void:
	if busy:
		return
	var b := int(best("whack"))
	var lines := [["Barnaby Bo", ["I've glued the Treasurer back together nine times. Nine! He's mostly glue.",
		"You do the hitting, I do the gluing. That's show business.",
		"The real ones complained. We put their complaint inside the Chairman."][randi() % 3]]]
	if b == 0:
		lines = [["Barnaby Bo", "Roll up! Whack the Board! All seven directors, true to life, made from their own letters!"],
			["Barnaby Bo",
			"One point each. Three for the Chairman, he's the gold hat, and he's QUICK. Wrench only, please, we've had incidents."],
			["Barnaby Bo", "Now and then it'll be your little friend there. Don't hit him. It's minus three, and it's rude."],
			["Pip", "Why am I IN it?"]]
	lines.append(w._choice([["Give me forty-five seconds.", start], ["I'm a pacifist.", func(): pass]]))
	w._talk(lines)

func start() -> void:
	busy = true
	left = LIMIT
	points = 0
	hits = 0
	_next = 1.0
	_swing = -1.0
	hud("%s  swing the wrench. Not at Pip!" % UI.key("melee"))
	say("Whack the Board!", UI.GOLD, 1.3)

func stop(why := "") -> void:
	busy = false
	hud_off()
	for h in holes:
		if h["state"] != "":
			h["state"] = "down"
	if why != "":
		Game.notify.emit(why, UI.CREAM)

func _process(delta: float) -> void:
	_heads(delta)
	if not busy or get_tree().paused:
		return
	var p := him().global_position
	if him().dead or Vector2(p.x - _c.x, p.z - _c.z).length() > R + 9.0:
		stop("Barnaby has put the lids back on.")
		return
	_fade_words(delta)
	left -= delta
	clock("%d     %d / %d" % [int(ceil(maxf(left, 0.0))), points, WANT], UI.RED if left < 10.0 else (UI.GOLD if points >= WANT else UI.CREAM))
	if left <= 0.0:
		_finish()
		return
	_next -= delta
	if _next <= 0.0:
		_pop()
		_next = lerpf(0.95, 0.5, 1.0 - left / LIMIT)
	if Input.is_action_just_pressed("melee") and _swing < 0.0:
		_swing = 0.1
	elif _swing >= 0.0:
		_swing -= delta
		if _swing < 0.0:
			_whack(p)

func _pop() -> void:
	var free := holes.filter(func(h): return h["state"] == "")
	if free.is_empty():
		return
	var h: Dictionary = free.pick_random()
	var roll := randf()
	h["kind"] = 1 if roll < 0.13 else (2 if roll < 0.27 else 0)
	for k in 3:
		(h["dolls"][k] as Node3D).visible = k == h["kind"]
	h["t"] = 0.0
	h["bent"] = 0.0
	h["stay"] = lerpf(2.1, 1.35, 1.0 - left / LIMIT) * (0.68 if h["kind"] == 1 else 1.0)
	h["state"] = "up"
	Sfx.play_at("jax_jump_spring", h["at"], -9.0, 1.3 if h["kind"] != 1 else 1.8)

func _heads(delta: float) -> void:
	for h in holes:
		if h["state"] == "":
			continue
		h["t"] += delta
		var neck: Node3D = h["neck"]
		var at: Vector3 = h["at"]
		var p := him().global_position
		if h["state"] == "up" or h["state"] == "down":
			neck.rotation.y = lerp_angle(neck.rotation.y, atan2(p.x - at.x, p.z - at.z), minf(delta * 8.0, 1.0))
		var high := 0.0
		match h["state"]:
			"up":
				var u := clampf(float(h["t"]) / 0.22, 0.0, 1.0)
				high = 1.0 + 2.2 * pow(u - 1.0, 3) + 1.2 * pow(u - 1.0, 2) if u < 1.0 else 1.0 + sin(float(h["t"]) * 9.0) * 0.03
				neck.rotation.z = sin(float(h["t"]) * 7.0) * 0.12
				if h["t"] > h["stay"]:
					h["state"] = "down"
					h["t"] = 0.0
			"hit":
				var u := clampf(float(h["t"]) / 0.35, 0.0, 1.0)
				neck.scale = Vector3(1.0 + sin(u * PI) * 0.45, 1.0 - sin(u * PI) * 0.6, 1.0 + sin(u * PI) * 0.45)
				neck.rotation.z = sin(u * 18.0) * 0.3 * (1.0 - u)
				high = 1.0 - u * u
				if u >= 1.0:
					h["state"] = ""
			"down":
				var u := clampf(float(h["t"]) / 0.2, 0.0, 1.0)
				high = 1.0 - u
				if u >= 1.0:
					h["state"] = ""
		neck.position.y = at.y + lerpf(-0.75, 0.5, high)
		if h["state"] == "":
			neck.scale = Vector3.ONE
			for d in h["dolls"]:
				(d as Node3D).visible = false

func _whack(p: Vector3) -> void:
	var pick := {}
	var near := REACH
	for h in holes:
		if h["state"] == "up":
			var d := Vector2(p.x - h["at"].x, p.z - h["at"].z).length()
			if d < near:
				near = d
				pick = h
	if pick.is_empty():
		return
	pick["state"] = "hit"
	pick["t"] = 0.0
	var at: Vector3 = pick["at"] + Vector3.UP * 1.5
	hits += 1
	if pick["kind"] == 2:
		points = maxi(points - 3, 0)
		say("Oi!  -3", UI.RED, 0.9)
		Sfx.play_at("hurt", at, 0.0, 1.7)
		Game.notify.emit("Pip: \"I'm keeping a list.\"", UI.ORANGE)
		return
	var worth := 3 if pick["kind"] == 1 else 1
	var before := points
	points += worth
	FX.sparks(at, Color(1.0, 0.85, 0.4), 16 if worth == 3 else 8, 5.0)
	FX.ring(at - Vector3.UP * 0.4, Color(1.0, 0.95, 0.75), 1.6, 0.22)
	FX.shake_near(at, 0.12)
	Sfx.play_at("hit", at, 2.0, 0.9 + randf() * 0.2)
	if worth == 3:
		Sfx.play_at("crystal", at, 0.0, 1.5)
	say("The Chairman!  +3" if worth == 3 else ["Bonk!", "Whack!", "Thud!", "Motion denied!", "Any other business?"][randi() % 5],
		UI.GOLD if worth == 3 else UI.CREAM, 0.55)
	if before < WANT and points >= WANT:
		say("%d!  Keep going!" % WANT, UI.GOLD, 1.2)

func _finish() -> void:
	var record := keep("whack", points)
	var pay := points * 3
	var first := false
	if points >= WANT:
		first = prize("whack", 320, 40 + pay)
		pay = 320 if first else 40 + pay
	else:
		Game.add_credits(pay)
	stop("%d points.%s  +%d credits" % [points, "  Your best yet!" if record and points > 1 else "", pay])
	if first:
		w._talk([["Barnaby Bo", "%d! The whole Board, flat as a fiver! I'll be gluing till Thursday." % points],
			["Pip", "Can I have the one of me? It's quite good. It's got my eye."]])
