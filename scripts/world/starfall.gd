class_name Starfall
extends Pastime
## Catching falling stars on Meridian, on a chart of the sky. A glow on the ground shows where each will come down. Be under it.
## Jump, and catch it higher, and it is worth more. Every one that is caught goes back up and joins the picture.

const SPOT := Vector2(-22, 30)
const R := 16.0
const LIMIT := 60.0
const WANT := 25
const FALL := 2.9
const HIGH := 34.0
## The picture they make, seen from the chart: a courier's winged letter. Points, and the lines between them.
const DOTS := [Vector2(-3, 1.6), Vector2(3, 1.6), Vector2(3, -2.2), Vector2(-3, -2.2), Vector2(0, -0.4), Vector2(-6.4, 3.6),
	Vector2(-10.6, 4.6), Vector2(-7.6, 1.2), Vector2(-5.2, -0.6), Vector2(6.4, 3.6), Vector2(10.6, 4.6), Vector2(7.6, 1.2),
	Vector2(5.2, -0.6)]
const LINES := [[0, 1], [1, 2], [2, 3], [3, 0], [0, 4], [4, 1], [0, 5], [5, 6], [6, 7], [7, 8], [1, 9], [9, 10], [10, 11], [11, 12]]

var left := 0.0
var points := 0
var chain := 0
var stars: Array = []            # {"at", "t", "time", "node", "mark", "gold"}
var _c := Vector3.ZERO
var _next := 0.0
var _sky: Array[Node3D] = []
var _threads: Array[Node3D] = []
var _count := 0

static func add_to(scene: Node3D) -> void:
	var s := Starfall.new()
	s.name = "Starfall"
	s.w = scene
	scene.add_child(s)

func _ready() -> void:
	_c = Vector3(SPOT.x, -99, SPOT.y)
	for k in 24:
		for r in [0.0, 8.0, R + 1.0]:
			_c.y = maxf(_c.y, Twilight.height_at(SPOT.x + sin(k * TAU / 24) * r, SPOT.y + cos(k * TAU / 24) * r))
	_c.y += 0.12
	var base := StaticBody3D.new()
	add_child(base)
	base.position = _c
	Build.cyl(base, R + 1.6, 3.0, Build.mat(Color(0.46, 0.4, 0.5), 0.9, 0.0, 0.0, "stone"), Vector3(0, -1.5, 0), Vector3.ZERO, R + 1.2, 48)
	Build.collider_cyl(base, R + 1.3, 3.0, Vector3(0, -1.5, 0))
	Build.cyl(base, R + 2.6, 0.4, Build.mat(Color(0.4, 0.34, 0.44), 0.9, 0.0, 0.0, "stone"), Vector3(0, -0.52, 0), Vector3.ZERO, R + 2.3, 48)
	Build.collider_cyl(base, R + 2.4, 0.4, Vector3(0, -0.52, 0))
	StarFloor.make(self, _c + Vector3.UP * 0.02, R + 0.9, Build.mat(Color(0.52, 0.46, 0.6), 0.7, 0.0, 0.0, "stone"),
		Build.mat(Color(0.1, 0.09, 0.2), 0.45, 0.1, 0.0, "stone"), Build.mat(Color(0.9, 0.7, 0.4), 0.4, 0.3, 0.1), Color(1.0, 0.9, 0.7), 31)
	StarFloor.keep_clear(self, SPOT, R + 4.0)
	_watchers()
	_picture()
	_show(DOTS.size() if won("starfall") else 0)

func _watchers() -> void:
	var out := (Twilight.CAMP - SPOT).normalized()
	var o := Vector3(out.x, 0, out.y)
	var side := o.cross(Vector3.UP)
	for k in 6:
		var a := atan2(o.x, o.z) + (k + 0.5) * TAU / 6.0
		var p := _c + Vector3(sin(a), 0, cos(a)) * (R + 3.4)
		p.y = Twilight.height_at(p.x, p.z)
		var b := Structures.stand(self, "ruins/road_post", p, Vector3(0.9, 2.6, 0.9), Vector3(1.0, 0.9, 1.0),
			{"glyph_stone": Color(0.52, 0.46, 0.54)}, rad_to_deg(a))
		Build.light(b, Vector3(0, 4.0, 0), Color(1.0, 0.84, 0.55), 1.1, 8.0)
	var stand := _c + o * (R + 6.0)
	stand.y = Twilight.height_at(stand.x, stand.z)
	# A telescope a good deal bigger than Ephraim needs
	var legs := StaticBody3D.new()
	add_child(legs)
	legs.position = stand + side * 3.2
	legs.position.y = Twilight.height_at(legs.position.x, legs.position.z)
	Build.collider_cyl(legs, 0.9, 2.4, Vector3(0, 1.2, 0))
	var brass := Build.mat(Color(0.88, 0.66, 0.34), 0.3, 0.8)
	var wood := Build.mat(Color(0.42, 0.28, 0.2), 0.8, 0.0, 0.0, "planks_dark")
	for k in 3:
		var a := k * TAU / 3.0
		var foot := Vector3(sin(a) * 1.3, 0, cos(a) * 1.3)
		var top := Vector3(0, 2.6, 0)
		Build.cyl(legs, 0.08, foot.distance_to(top), wood, (foot + top) * 0.5, Vector3.ZERO, 0.06,
			8).basis = Basis(Quaternion(Vector3.UP, (top - foot).normalized()))
	var tube := Build.pivot(legs, Vector3(0, 2.8, 0), Vector3(-38, rad_to_deg(atan2(-o.x, -o.z)) + 180.0, 0))
	Build.cyl(tube, 0.34, 2.6, Build.mat(Color(0.2, 0.18, 0.36), 0.4, 0.2, 0.0, "paint"), Vector3(0, 0, -0.5), Vector3(90, 0, 0), -1.0, 22)
	Build.cyl(tube, 0.24, 1.2, brass, Vector3(0, 0, 1.2), Vector3(90, 0, 0), 0.2, 18)
	for z in [-1.78, -0.9, 0.0, 0.74]:
		Build.torus(tube, 0.32, 0.41, brass, Vector3(0, 0, z), Vector3(90, 0, 0))
	Build.sphere(tube, 0.33, Build.mat(Color(0.6, 0.8, 1.0, 0.5), 0.03, 0.2), Vector3(0, 0, -1.8), Vector3(1, 1, 0.25), 18)
	for g in [["outlands/wayfarer_tent", 8.6, 4.8, 200.0, 0.62, Vector3(4.4, 3.4, 4.4)],
			["props/prop_bench", -3.4, 1.4, 180.0, 1.0, Vector3(1.9, 0.9, 0.8)], ["props/prop_campfire", 3.8, 5.2, 0.0, 0.8, Vector3.ZERO],
			["dress/pots", -5.2, 2.6, 0.0, 0.8, Vector3(1.2, 0.8, 1.2)]]:
		var p := stand + side * float(g[1]) + o * float(g[2])
		p.y = Twilight.height_at(p.x, p.z)
		if g[5] == Vector3.ZERO:
			Models.place(self, g[0], p, g[3], g[4])
			Build.light(self, p + Vector3.UP, Color(1.0, 0.62, 0.32), 1.8, 8.0)
		else:
			Structures.stand(self, g[0], p, g[5], g[4], {}, rad_to_deg(atan2(o.x, o.z)) + float(g[3]))
	NPC.create(self, "ephraim", "Ephraim", "Watches the sky", stand + Vector3(0, 0, 0), rad_to_deg(atan2(-o.x, -o.z)),
		{"skin": Color(0.82, 0.64, 0.52), "hair": Color(0.88, 0.88, 0.9), "hair_style": "long", "hat": "", "outfit": "coat",
		"top": Color(0.24, 0.2, 0.42), "top2": Color(0.9, 0.7, 0.4), "accent": Color(0.9, 0.7, 0.4), "pants": Color(0.28, 0.24, 0.32)},
		_talk)

func _picture() -> void:
	var away := Vector3(SPOT.x - Twilight.CAMP.x, 0, SPOT.y - Twilight.CAMP.y).normalized()
	var right := away.cross(Vector3.UP)
	var mid := _c + away * 34.0 + Vector3.UP * 62.0
	var place := func(d: Vector2) -> Vector3: return mid + right * d.x * 2.6 + (Vector3.UP * 0.8 - away * 0.6) * d.y * 2.6
	# So far up that the haze would swallow anything ordinary
	var shine := func(c: Color) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		m.disable_fog = true
		m.no_depth_test = false
		return m
	var bright: StandardMaterial3D = shine.call(Color(2.2, 1.95, 1.4))
	var thread: StandardMaterial3D = shine.call(Color(0.95, 1.05, 1.5))
	for d in DOTS:
		var s := Build.sphere(self, 0.85, bright, place.call(d), Vector3.ONE, 10)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sky.append(s)
	for l in LINES:
		var a: Vector3 = place.call(DOTS[l[0]])
		var b: Vector3 = place.call(DOTS[l[1]])
		var t := Build.cyl(self, 0.17, a.distance_to(b), thread, (a + b) * 0.5, Vector3.ZERO, -1.0, 6)
		t.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_threads.append(t)

func _show(n: int) -> void:
	_count = clampi(n, 0, DOTS.size())
	for i in _sky.size():
		_sky[i].visible = i < _count
	for i in _threads.size():
		_threads[i].visible = LINES[i][0] < _count and LINES[i][1] < _count

func _talk() -> void:
	if busy:
		return
	var lines := [["Ephraim", ["They're falling thick tonight. It's always tonight, here.", "I'm too old to run. I just point.",
		"Did you see that one? No? Well. There'll be another."][randi() % 3]]]
	if best("starfall") == 0.0:
		lines = [["Ephraim", "Forty years I've watched the night side of the sky. And bits of it FALL OFF."],
			["Ephraim",
			"Somebody ought to catch them. There's a glow on the ground where each is coming down. Stand in it, and hold out your hands."],
			["Ephraim", "And if you jump, you'll have it a moment sooner. They like that. They go back up brighter."]]
	elif won("starfall"):
		lines = [["Ephraim", ["Look up! That's yours, that is. A letter, with wings on.",
			"I've written it in the book. 'The Courier.' Page one of the new ones."][randi() % 2]]]
	lines.append(w._choice([["I'll catch them.", start], ["Just looking.", func(): pass]]))
	w._talk(lines)

func start() -> void:
	if foes_near(_c, R + 6.0):
		Game.notify.emit("Not with company about. Clear them off first.", UI.ORANGE)
		return
	busy = true
	left = LIMIT
	points = 0
	chain = 0
	_next = 1.2
	_show(0)
	hud("Stand in the glow. Jump to catch one higher, for more.")
	say("Look up!", UI.GOLD, 1.8)

func stop(why := "") -> void:
	busy = false
	hud_off()
	for s in stars:
		(s["node"] as Node).queue_free()
		(s["mark"] as Node).queue_free()
	stars.clear()
	if won("starfall"):
		_show(DOTS.size())
	if why != "":
		Game.notify.emit(why, UI.CREAM)

func _process(delta: float) -> void:
	if not busy or get_tree().paused:
		return
	var p := him().global_position
	if him().dead or Vector2(p.x - _c.x, p.z - _c.z).length() > R + 14.0:
		stop("The sky goes quiet.")
		return
	_fade_words(delta)
	left -= delta
	clock("%d     %d / %d" % [int(ceil(maxf(left, 0.0))), points, WANT], UI.RED if left < 10.0 else (UI.GOLD if points >= WANT else UI.CREAM))
	if left <= 0.0:
		_finish()
		return
	_next -= delta
	if _next <= 0.0 and left > FALL:
		_drop_one()
		_next = lerpf(1.9, 1.05, 1.0 - left / LIMIT)
	for s in stars.duplicate():
		s["t"] += delta
		var u: float = s["t"] / s["time"]
		var n: Node3D = s["node"]
		var at: Vector3 = s["at"]
		n.global_position = at + Vector3(6.0, HIGH, -3.0) * (1.0 - u)
		n.rotation.y += delta * 5.0
		(s["mark"] as Node3D).scale = Vector3.ONE * lerpf(1.7, 0.85, u)
		var gap := Vector2(p.x - n.global_position.x, p.z - n.global_position.z).length()
		var up := n.global_position.y - p.y
		if gap < 1.7 and up < 2.5 and up > -0.6:
			_catch(s, not him().is_on_floor() and p.y > at.y + 0.7)
		elif u >= 1.0:
			_miss(s)

func _drop_one() -> void:
	var p := him().global_position
	var at := _c
	for k in 30:
		var a := randf() * TAU
		var r := sqrt(randf()) * (R - 1.5)
		at = _c + Vector3(sin(a) * r, 0.1, cos(a) * r)
		var d := Vector2(p.x - at.x, p.z - at.z).length()
		if d > 3.0 and d < 13.0 and stars.all(func(s): return s["at"].distance_to(at) > 4.0):
			break
	var gold := randf() < 0.17
	var tint := Color(1.0, 0.8, 0.3) if gold else [Color(0.75, 0.9, 1.0), Color(1.0, 0.86, 0.95), Color(0.85, 1.0, 0.88)].pick_random() as Color
	var n := Node3D.new()
	add_child(n)
	var hot := Build.glow(tint, 4.5)
	for k in 5:
		var a := k * TAU / 5.0
		Build.cyl(n, 0.17, 0.6, hot, Vector3(sin(a) * 0.3, cos(a) * 0.3, 0), Vector3(0, 0, -rad_to_deg(a)), 0.0,
			5).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.sphere(n, 0.27, hot, Vector3.ZERO, Vector3(1, 1, 0.7), 12).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.light(n, Vector3.ZERO, tint, 2.6, 9.0)
	var tail := Build.cyl(n, 0.2, 4.6, Build.glow(Color(tint, 0.4), 2.4), Vector3.ZERO, Vector3.ZERO, 0.0, 8)
	tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tail.top_level = false
	tail.position = Vector3(0, 2.4, 0)
	var time := FALL * (0.74 if gold else 1.0)
	var mark := Build.torus(self, 1.15, 1.5, Build.glow(tint, 2.6), at + Vector3.UP * 0.02)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stars.append({"at": at, "t": 0.0, "time": time, "node": n, "mark": mark, "gold": gold, "tint": tint})
	n.global_position = at + Vector3(6.0, HIGH, -3.0)
	Sfx.play_at("crystal", at, -10.0, 1.7 if gold else 1.3)

func _catch(s: Dictionary, high: bool) -> void:
	stars.erase(s)
	(s["mark"] as Node).queue_free()
	chain += 1
	var worth := (3 if s["gold"] else 1) + (1 if high else 0)
	points += worth
	var n: Node3D = s["node"]
	FX.flash(n.global_position, s["tint"], 2.2, 0.25)
	FX.sparks(n.global_position, s["tint"], 14, 5.0)
	Sfx.play_at("crystal", n.global_position, 1.0, minf(0.7 + chain * 0.07, 2.0))
	say("%s+%d" % ["High!  " if high else "", worth], UI.GOLD if worth > 1 else UI.CREAM, 0.6)
	if points >= WANT and points - worth < WANT:
		say("That's the picture! Keep going!", UI.GOLD, 1.6)
	var i := _count
	var to: Vector3 = _sky[mini(i, _sky.size() - 1)].global_position
	var want := clampi(int(float(points) / WANT * DOTS.size()), 0, DOTS.size())
	var t := n.create_tween()
	t.tween_property(n, "global_position", to, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func():
		n.queue_free()
		if busy or want >= DOTS.size():
			_show(maxi(_count, want)))

func _miss(s: Dictionary) -> void:
	stars.erase(s)
	chain = 0
	(s["mark"] as Node).queue_free()
	(s["node"] as Node).queue_free()
	FX.ring(s["at"] + Vector3.UP * 0.1, s["tint"], 2.4, 0.4)
	FX.sparks(s["at"] + Vector3.UP * 0.2, s["tint"], 8, 3.0)
	Sfx.play_at("ui", s["at"], -8.0, 0.6)

func _finish() -> void:
	var record := keep("starfall", points)
	var pay := points * 3
	var first := false
	if points >= WANT:
		first = prize("starfall", 340, 50 + pay)
		pay = 340 if first else 50 + pay
	else:
		Game.add_credits(pay)
	stop("%d points of starlight.%s  +%d credits" % [points, "  Your best yet!" if record and points > 1 else "", pay])
	if first:
		w._talk([["Ephraim", "Look UP, courier. That wasn't there this morning. Or this evening. Whichever it is."],
			["Pip", "It's a letter. With wings. Jax, somebody's put US in the SKY."],
			["Ephraim", "Not somebody. You did. I only wrote it down."]])
