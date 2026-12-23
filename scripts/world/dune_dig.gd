class_name DuneDig
extends Pastime
## The Dune Sea on Solenne: a giant lying in the sand, a ship that sailed into it, and Zeb, who digs. Zeb lends Pip a detector.
## Pip ticks faster the nearer Jax is to something, and there are eight somethings. They go on show in Zeb's tent.

const CAMP := Vector2(80, 42)
const REACH := 30.0
const RELICS := [
	["A Builder's Spoon", "Proves the Builders had soup. This changes everything, says Zeb."],
	["Half a Statue's Nose", "The good half."],
	["A Sandwich", "Eleven thousand years old. Pip has asked everybody to stop sniffing it."],
	["The Key to Something", "Zeb has tried it in every lock in Saltreach. People have started to complain."],
	["A Teapot, Slightly Haunted", "It is always warm. Nobody has ever put anything in it."],
	["The Bell That Won't Ring", "Ring it. Go on. See?"],
	["A Very Small Crown", "Either a king had a tiny head, or somebody had a very important cat."],
	["Another Spoon", "TWO spoons. It was a dinner PARTY."],
]

var sites: Array[Vector3] = []
var _table: Array[Node3D] = []
var _tick := 0.0
var _near := -1
var _digging := 0.0
var _shown: Node3D
var _use: Interactable
var _meter := ""

static func add_to(scene: Node3D) -> void:
	var d := DuneDig.new()
	d.name = "DuneDig"
	d.w = scene
	scene.add_child(d)

## Ground that is spoken for, so that the desert's own rocks and shrubs leave it alone.
static func on(p: Vector2) -> bool:
	for g in [[CAMP, 11.0], [Vector2(112, 28), 9.0], [Vector2(124, 37), 6.0], [Vector2(98, 4), 13.0], [Vector2(138, 67), 8.0],
			[Vector2(104, 44), 3.5], [Vector2(118, 20), 3.5], [Vector2(101, 22), 3.5], [Vector2(131, 26), 3.5]]:
		if p.distance_to(g[0]) < g[1]:
			return true
	return false

static func found() -> int:
	var n := 0
	for i in RELICS.size():
		if Game.flags.has("relic_%d" % i):
			n += 1
	return n

func _at(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, Dunes.height_at(x, z) + lift, z)

func _ready() -> void:
	_giant()
	_barge()
	_camp()
	_use = Interactable.create(self, Vector3(0, -500, 0), "Dig here", _dig, 2.4, func(): return _near >= 0 and _digging <= 0.0)
	for k in 5:
		await get_tree().physics_frame
	if is_inside_tree():
		_bury()

# ------------------------------------------------------------------ what lies about in the sand
func _giant() -> void:
	var stone := {"glyph_stone": Color(0.86, 0.68, 0.48), "brass_trim": Color(0.9, 0.72, 0.4)}
	var head := Structures.stand(self, "ruins/colossus_head", _at(112, 28, -2.6), Vector3(3.6, 4.4, 3.4), 3.1, stone, 294.0)
	head.rotation_degrees.x = -24.0
	StarFloor.keep_clear(self, Vector2(112, 28), 8.0)
	# One hand up out of the dune, as if to ask a question
	var rock := Build.mat(Color(0.84, 0.66, 0.46), 0.9, 0.0, 0.0, "stone")
	var hand := StaticBody3D.new()
	add_child(hand)
	hand.position = _at(124.0, 37.0, -0.8)
	hand.rotation_degrees = Vector3(-14, 130, 9)
	Build.box(hand, Vector3(3.4, 5.4, 1.5), rock, Vector3(0, 1.9, 0))
	Build.collider_box(hand, Vector3(3.4, 5.4, 1.5), Vector3(0, 1.9, 0))
	Build.cyl(hand, 1.5, 3.0, rock, Vector3(0, -1.0, 0), Vector3.ZERO, 1.3, 14)
	for k in 4:
		var x := -1.26 + k * 0.84
		var long: float = [1.5, 1.95, 1.8, 1.35][k]
		var joint := Build.pivot(hand, Vector3(x, 4.5, 0), Vector3(-10 - k * 3, 0, (1.5 - k) * 5.0))
		Build.box(joint, Vector3(0.76, long, 0.86), rock, Vector3(0, long * 0.5, 0))
		var tip := Build.pivot(joint, Vector3(0, long, 0), Vector3(-20 - k * 8, 0, 0))
		Build.box(tip, Vector3(0.7, long * 0.72, 0.78), rock, Vector3(0, long * 0.34, 0))
		if k == 2:
			Build.torus(joint, 0.44, 0.56, Build.mat(Color(0.9, 0.7, 0.36), 0.35, 0.7), Vector3(0, long * 0.3, 0))
	var thumb := Build.pivot(hand, Vector3(1.6, 1.8, 0.2), Vector3(-12, 0, -46))
	Build.box(thumb, Vector3(0.95, 2.0, 0.95), rock, Vector3(0, 0.9, 0))
	Build.box(Build.pivot(thumb, Vector3(0, 1.9, 0), Vector3(-24, 0, 18)), Vector3(0.85, 1.3, 0.85), rock, Vector3(0, 0.5, 0))
	StarFloor.keep_clear(self, Vector2(124, 37), 5.0)
	# And the toes, a long way off, which gives an idea of the rest
	for k in 5:
		var big := 1.5 - k * 0.2
		var p := _at(134.0 + k * 2.1, 66.0 + k * 0.5, -big * 0.3)
		Build.sphere(self, big, rock, p, Vector3(0.8, 1.0, 1.15), 16)
		Build.collider_cyl(_solid(p), big * 0.8, big * 1.8, Vector3(0, 0.1, 0))
		Build.box(self, Vector3(big * 0.8, 0.16, big * 0.5), Build.mat(Color(0.93, 0.8, 0.62), 0.6, 0.0, 0.0, "stone"),
			p + Vector3(0, big * 0.78, big * 0.72), Vector3(38, 0, 0))
	StarFloor.keep_clear(self, Vector2(138, 67), 7.0)
	for g in [[104.0, 44.0, 1.4, 16.0], [118.0, 20.0, 1.0, -22.0], [101.0, 22.0, 0.8, 30.0], [131.0, 26.0, 1.2, -12.0]]:
		var o := Structures.stand(self, "ruins/obelisk", _at(g[0], g[1], -1.8 * float(g[2])), Vector3(2.4, 7.0, 2.4), g[2], stone, float(g[3]) * 7.0)
		o.rotation_degrees.z = g[3]
		StarFloor.keep_clear(self, Vector2(g[0], g[1]), 3.0)

func _solid(p: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	add_child(b)
	b.position = p
	return b

func _barge() -> void:
	# She was a good ship. It was a bad map
	var p := _at(98.0, 4.0, -1.6)
	var b := _solid(p)
	b.rotation_degrees = Vector3(7, 38, -13)
	Models.place(b, "outlands/shipwreck", Vector3.ZERO, 0.0, 0.74, {"planks_wood": Color(0.72, 0.56, 0.4), "bark_old": Color(0.56, 0.42, 0.32)})
	Build.collider_box(b, Vector3(5.0, 4.6, 22.0), Vector3(-1.4, 0.8, 0.6))
	StarFloor.keep_clear(self, Vector2(98, 4), 11.0)

func _camp() -> void:
	var c := _at(CAMP.x, CAMP.y)
	StarFloor.keep_clear(self, CAMP, 8.0)
	var canvas := Build.mat(Color(0.92, 0.82, 0.62), 0.9, 0.0, 0.0, "canvas")
	var stripe := Build.mat(Color(0.2, 0.52, 0.56), 0.9, 0.0, 0.0, "canvas")
	var wood := Build.mat(Color(0.5, 0.36, 0.24), 0.85, 0.0, 0.0, "planks")
	# An open-sided tent over a long table
	for x in [-3.4, 3.4]:
		for z in [-2.2, 2.2]:
			var q := _at(CAMP.x + x, CAMP.y + z)
			Build.cyl(self, 0.09, 3.4, wood, q + Vector3(0, 1.6, 0), Vector3.ZERO, 0.07, 8)
			Build.collider_cyl(_solid(q), 0.14, 3.0, Vector3(0, 1.5, 0))
	for k in 8:
		for s in [-1, 1]:
			Build.box(self, Vector3(1.0, 0.06, 2.9), canvas if k % 2 else stripe, c + Vector3(-3.5 + k * 1.0, 3.55, s * 1.3), Vector3(s * 24.0, 0, 0))
			Build.box(self, Vector3(0.98, 0.42, 0.04), canvas if k % 2 else stripe, c + Vector3(-3.5 + k * 1.0, 2.78, s * 2.62))
	Build.cyl(self, 0.06, 8.2, wood, c + Vector3(0, 4.12, 0), Vector3(0, 0, 90), -1.0, 8)
	var table := _solid(c)
	Build.box(table, Vector3(5.8, 0.12, 1.3), wood, Vector3(0, 0.95, 0))
	Build.collider_box(table, Vector3(5.8, 1.0, 1.3), Vector3(0, 0.5, 0))
	Build.box(table, Vector3(5.86, 0.03, 0.7), Build.mat(Color(0.7, 0.24, 0.22), 0.95, 0.0, 0.0, "cloth"), Vector3(0, 1.02, 0))
	for x in [-2.6, 0.0, 2.6]:
		Build.box(table, Vector3(0.14, 1.0, 1.1), wood, Vector3(x, 0.45, 0))
	for i in RELICS.size():
		var spot := Build.pivot(table, Vector3(-2.5 + i * 0.715, 1.04, 0))
		Build.cyl(spot, 0.22, 0.05, Build.mat(Color(0.3, 0.2, 0.15), 0.7, 0.0, 0.0, "planks_dark"), Vector3(0, 0.02, 0), Vector3.ZERO, -1.0, 16)
		Build.box(spot, Vector3(0.34, 0.12, 0.02), Build.mat(Color(0.96, 0.92, 0.82), 0.9), Vector3(0, 0.06, 0.42), Vector3(-30, 0, 0))
		var r := _relic(spot, i)
		r.position.y = 0.06
		r.visible = Game.flags.has("relic_%d" % i)
		_table.append(r)
	Build.light(self, c + Vector3(0, 2.7, 0), Color(1.0, 0.84, 0.58), 1.7, 8.0)
	for g in [["props/prop_tent", -7.0, 1.6, 100.0, 1.0, Vector3(2.4, 1.8, 3.0)],
			["props/prop_crate_wood", 5.0, -2.4, 20.0, 0.9, Vector3(1.1, 1.0, 1.1)],
			["dress/pots", 4.8, 1.8, 0.0, 0.9, Vector3(1.3, 0.9, 1.3)], ["dress/cart", 6.6, 0.4, 150.0, 1.0, Vector3(1.6, 1.2, 2.6)],
			["props/prop_barrel", -4.6, -2.6, 0.0, 0.9, Vector3(0.8, 1.0, 0.8)]]:
		Structures.stand(self, g[0], _at(CAMP.x + g[1], CAMP.y + g[2]), g[5], g[4], {}, g[3])
	Cottage.board(self, "MUSEUM OF WHAT WE FOUND", c + Vector3(0, 3.1, -2.75), Color(0.16, 0.36, 0.42), "metal", Color(1.0, 0.92, 0.74), 7.4)
	(get_child(get_child_count() - 1) as Node3D).position = c + Vector3(0, 3.1, -2.84)
	(get_child(get_child_count() - 1) as Node3D).rotation.y = PI
	Interactable.create(self, c + Vector3(0, 1.2, 1.1), "Look at the finds", _look, 2.6)
	NPC.create(self, "zeb", "Zeb", "Digs", _at(CAMP.x - 4.6, CAMP.y + 0.4), 70.0,
		{"skin": Color(0.46, 0.31, 0.23), "hair": Color(0.9, 0.88, 0.84), "hair_style": "short", "hat": "ranger", "outfit": "vest",
		"top": Color(0.86, 0.72, 0.5), "top2": Color(0.2, 0.52, 0.56), "accent": Color(0.2, 0.52, 0.56), "pants": Color(0.46, 0.36, 0.28),
		"tash": true}, _talk)

func _look() -> void:
	var lines := []
	for i in RELICS.size():
		if Game.flags.has("relic_%d" % i):
			lines.append(["Zeb's label", "%s. %s" % [String(RELICS[i][0]).to_upper(), RELICS[i][1]]])
	if lines.is_empty():
		lines = [["Zeb's label", "THIS SPACE RESERVED FOR SOMETHING AMAZING. (Eight times.)"]]
	w._talk(lines)

func _talk() -> void:
	var n := found()
	if not Game.flags.has("detector"):
		w._talk([["Zeb", "There's a giant under here. Head over there, hand over there, toes WAY over there. I've been digging nine years and I've found one toe."], ["Zeb", "I built a detector, but I'm deaf in the good ear. Your robot, though. He's got lovely ears."], ["Pip", "They're sensor fins. But thank you."], ["Zeb", "Walk about in the sand. When he ticks, you're near. When he ticks fast, DIG."]], func():
			Game.flags["detector"] = true
			Game.save_game()
			Game.notify.emit("Pip has a detector. Eight things are buried in the Dune Sea.", UI.GOLD))
	elif n >= RELICS.size():
		w._talk([["Zeb", ["All eight! I've had to buy a second tablecloth.",
			"People come from Saltreach to see it. Two people. But they came TWICE.", "I still want that toe."][randi() % 3]]])
	else:
		w._talk([["Zeb", "%d out of eight! %s" % [n, ["Try round the giant's head. Things roll downhill.",
			"Have you been over by the old ship?", "Slowly, now. Let the little fellow listen."][randi() % 3]]]])

# ------------------------------------------------------------------ the relics
func _relic(parent: Node3D, i: int) -> Node3D:
	var n := Build.pivot(parent)
	var gold := Build.mat(Color(0.95, 0.76, 0.36), 0.28, 0.85)
	var stone := Build.mat(Color(0.8, 0.7, 0.56), 0.9, 0.0, 0.0, "stone")
	match i:
		0, 7:
			var m := gold if i == 0 else Build.mat(Color(0.78, 0.82, 0.86), 0.25, 0.85)
			Build.sphere(n, 0.13, m, Vector3(0, 0.5, 0), Vector3(1, 1.3, 0.35), 16)
			Build.cyl(n, 0.025, 0.36, m, Vector3(0, 0.2, 0), Vector3.ZERO, 0.035, 8)
			Build.sphere(n, 0.045, m, Vector3(0, 0.03, 0), Vector3.ONE, 10)
		1:
			Build.prism(n, Vector3(0.34, 0.42, 0.26), stone, Vector3(0, 0.22, 0), Vector3(12, 0, 0))
			for s in [-1, 1]:
				Build.sphere(n, 0.09, stone, Vector3(s * 0.12, 0.08, 0.08), Vector3.ONE, 12)
		2:
			for g in [[0.05, Color(0.62, 0.5, 0.36)], [0.12, Color(0.4, 0.5, 0.3)], [0.17, Color(0.72, 0.46, 0.34)], [0.24, Color(0.62, 0.5, 0.36)]]:
				Build.prism(n, Vector3(0.44, 0.07, 0.34), Build.mat(g[1], 0.95, 0.0, 0.0, "stone"), Vector3(0, g[0], 0)).scale = Vector3(1, 0.9, 1)
				Build.box(n, Vector3(0.42, 0.06, 0.32), Build.mat(g[1], 0.95, 0.0, 0.0, "stone"), Vector3(0, g[0], 0), Vector3(0, 4.0 * g[0] * 20.0, 0))
		3:
			Build.torus(n, 0.08, 0.14, gold, Vector3(0, 0.46, 0), Vector3(90, 0, 0))
			Build.cyl(n, 0.03, 0.34, gold, Vector3(0, 0.2, 0), Vector3.ZERO, -1.0, 8)
			for y in [0.06, 0.13]:
				Build.box(n, Vector3(0.12, 0.04, 0.04), gold, Vector3(0.07, y, 0))
		4:
			var glaze := Build.mat(Color(0.3, 0.6, 0.62), 0.2, 0.1)
			Build.sphere(n, 0.17, glaze, Vector3(0, 0.17, 0), Vector3(1.1, 0.9, 1.1), 18)
			Build.sphere(n, 0.05, gold, Vector3(0, 0.36, 0), Vector3.ONE, 10)
			Build.cyl(n, 0.045, 0.22, glaze, Vector3(0.22, 0.22, 0), Vector3(0, 0, -52), 0.022, 10)
			Build.torus(n, 0.08, 0.115, glaze, Vector3(-0.2, 0.19, 0), Vector3(90, 0, 0))
			for k in 2:
				Build.sphere(n, 0.022, Build.glow(Color(0.6, 1.0, 0.8), 2.0), Vector3(-0.05 + 0.1 * k, 0.2, 0.17), Vector3.ONE, 8)
		5:
			Build.cyl(n, 0.2, 0.28, gold, Vector3(0, 0.2, 0), Vector3.ZERO, 0.1, 20)
			Build.torus(n, 0.17, 0.23, gold, Vector3(0, 0.07, 0))
			Build.sphere(n, 0.1, gold, Vector3(0, 0.34, 0), Vector3.ONE, 14)
			Build.torus(n, 0.04, 0.07, gold, Vector3(0, 0.48, 0), Vector3(90, 0, 0))
		6:
			Build.torus(n, 0.12, 0.17, gold, Vector3(0, 0.08, 0))
			for k in 6:
				var a := k * TAU / 6.0
				Build.cyl(n, 0.035, 0.18, gold, Vector3(sin(a) * 0.145, 0.18, cos(a) * 0.145), Vector3.ZERO, 0.0, 6)
				Build.sphere(n, 0.026, Build.glow([Color(1.0, 0.3, 0.3), Color(0.3, 0.8, 1.0)][k % 2], 1.2),
					Vector3(sin(a) * 0.17, 0.09, cos(a) * 0.17), Vector3.ONE, 8)
	return n

func _bury() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var space := get_world_3d().direct_space_state
	for i in RELICS.size():
		# One near each thing worth looking at, the rest wherever there is open sand
		var home: Vector2 = [Vector2(112, 28), Vector2(124, 37), Vector2(98, 4), Vector2(138, 64), Vector2(92, 54), Vector2(130, 14),
			Vector2(84, 14), Vector2(116, 62)][i]
		var at := Vector3.ZERO
		for k in 90:
			var a := rng.randf() * TAU
			var r := rng.randf_range(7.0, 11.0 + k * 0.12)
			var p := home + Vector2(sin(a), cos(a)) * r
			var h := Dunes.height_at(p.x, p.y)
			var steep := 0.0
			for j in 6:
				steep = maxf(steep, absf(Dunes.height_at(p.x + sin(j) * 1.6, p.y + cos(j) * 1.6) - h))
			if steep > 0.9 or Saltreach.bare(p) < 5.0 or sites.any(func(s): return Vector2(s.x, s.z).distance_to(p) < 12.0):
				continue
			var q := PhysicsShapeQueryParameters3D.new()
			var ball := CylinderShape3D.new()
			ball.radius = 1.8
			ball.height = 2.4
			q.shape = ball
			q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, h + 2.2, p.y))
			if not space.intersect_shape(q, 2).is_empty():
				continue
			at = Vector3(p.x, h, p.y)
			break
		sites.append(at if at != Vector3.ZERO else _at(home.x + 9.0, home.y))

func _process(delta: float) -> void:
	if _shown:
		_shown.rotation.y += delta * 2.2
	if sites.is_empty() or not Game.flags.has("detector") or found() >= RELICS.size():
		_near = -1
		return
	var p := him().global_position
	if _digging > 0.0:
		_dig_on(delta)
		return
	var gap := 999.0
	var which := -1
	for i in sites.size():
		if not Game.flags.has("relic_%d" % i):
			var d := Vector2(p.x - sites[i].x, p.z - sites[i].z).length()
			if d < gap:
				gap = d
				which = i
	_near = which if gap < 1.9 and absf(p.y - sites[which].y) < 2.0 else -1
	if _near >= 0:
		_use.global_position = sites[_near] + Vector3.UP * 0.6
	else:
		_use.global_position = Vector3(0, -500, 0)
	if gap > REACH or him().dead or w.dialogue.active:
		if _meter != "":
			_meter = ""
			hud_off()
		return
	var near := 1.0 - gap / REACH
	var bars := 1 + int(near * 7.99)
	var now := "PIP HEARS   %s%s" % ["|".repeat(bars), ".".repeat(8 - bars)]
	if _meter == "":
		hud()
	if now != _meter:
		_meter = now
		_hint.text = now
		_hint.add_theme_color_override("font_color", UI.CYAN.lerp(UI.GOLD, near))
	_tick -= delta
	if _tick <= 0.0:
		_tick = lerpf(1.25, 0.11, pow(near, 0.8))
		Sfx.play_at("ui", p + Vector3.UP * 1.6, lerpf(-12.0, -3.0, near), lerpf(0.9, 1.9, near))

func _dig() -> void:
	if _near < 0:
		return
	_digging = 1.5
	_tick = 0.0
	_use.global_position = Vector3(0, -500, 0)

func _dig_on(delta: float) -> void:
	hold_still()
	_digging -= delta
	_tick -= delta
	var at := sites[_near]
	if _tick <= 0.0:
		_tick = 0.45
		him().model.attack(int(_digging * 3.0) % 3)
		FX.dust(at + Vector3.UP * 0.1, 9, 0.7, Color(0.93, 0.78, 0.55, 0.7), 2.4)
		FX.debris(at + Vector3.UP * 0.1, Color(0.9, 0.74, 0.5), 7, 4.5, 0.14)
		Sfx.play_at("hit", at, -6.0, 0.7)
	if _digging <= 0.0:
		_up(_near)

func _up(i: int) -> void:
	Game.flags["relic_%d" % i] = true
	Game.add_credits(45)
	Game.save_game()
	var at := sites[i]
	_shown = _relic(self, i)
	_shown.global_position = at
	_shown.scale = Vector3.ONE * 1.9
	var t := _shown.create_tween()
	t.tween_property(_shown, "global_position", at + Vector3.UP * 2.1, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	FX.flash(at + Vector3.UP * 1.2, Color(1.0, 0.88, 0.5), 2.6, 0.35)
	Sfx.sting("item")
	_table[i].visible = true
	_near = -1
	var n := found()
	var lines := [["Pip", "%s! %s" % [RELICS[i][0], RELICS[i][1]]]]
	if n >= RELICS.size():
		Game.flags["won_dig"] = true
		Game.add_credits(350)
		Game.add_xp(160)
		Sfx.sting("mission")
		settle()
		Game.notify.emit("All eight finds!  +350 credits", UI.GOLD)
		lines.append(["Pip", "That's everything down there. Except the giant. Let's leave him the giant."])
	else:
		Game.notify.emit("%s  (%d / %d)  +45 credits" % [RELICS[i][0], n, RELICS.size()], UI.GOLD)
	w._talk(lines, func():
		if _shown:
			_shown.queue_free()
			_shown = null)
