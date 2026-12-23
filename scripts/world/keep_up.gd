class_name KeepUp
extends Pastime
## Keep It Up, on the Court off Port Halcyon's Promenade. A beach ball the size of a cow and a wind that means it: get under it,
## and do not let it touch the ground. Jump into it to send it higher, for two. After a while they throw in another one.

const WANT := 30
const BALL := 0.85

var balls: Array = []            # {"node", "mark", "at", "go", "spin"}
var points := 0
var _c := Vector3.ZERO
var _r := 14.0
var _wind := Vector3.ZERO
var _gust := Vector3.ZERO
var _turn := 0.0
var _served := 0
var _sock: Node3D

static func add_to(scene: Node3D) -> void:
	var k := KeepUp.new()
	k.name = "KeepUp"
	k.w = scene
	scene.add_child(k)

func _ready() -> void:
	_c = Skyport.centre("court")
	_r = Skyport.MESAS["court"][1]
	StarFloor.arena(self, _c + Vector3.UP * 0.01, _r - 1.2, Build.mat(Color(0.93, 0.84, 0.7), 0.7, 0.0, 0.0, "slabs"),
		Build.mat(Color(0.16, 0.42, 0.56), 0.55, 0.05, 0.0, "slabs"), Build.mat(Color(0.98, 0.62, 0.3), 0.5, 0.05), Color(1.0, 0.9, 0.6),
		{"motif": "petals", "inner": 2.2, "bands": 2.6, "salt": 5})
	var door: float = Skyport.bridge_angles("court")[0]
	var post := Build.mat(Color(0.95, 0.94, 0.9), 0.4)
	var tints := [Color(0.95, 0.35, 0.4), Color(1.0, 0.78, 0.3), Color(0.3, 0.7, 0.86), Color(0.5, 0.78, 0.4)]
	# Bunting from pole to pole, all the way round but for the way in
	var tops := []
	for k in 9:
		var a := door + (k + 0.5) * TAU / 9.0
		var p := _c + Vector3(sin(a), 0, cos(a)) * (_r - 0.7)
		var b := StaticBody3D.new()
		add_child(b)
		b.position = p
		Build.collider_cyl(b, 0.2, 5.0, Vector3(0, 2.5, 0))
		Build.cyl(b, 0.09, 5.4, post, Vector3(0, 2.7, 0), Vector3.ZERO, 0.07, 10)
		Build.sphere(b, 0.17, Skyport.m_gold(), Vector3(0, 5.45, 0), Vector3.ONE, 12)
		tops.append(p + Vector3.UP * 5.2)
	for k in 8:
		for j in 7:
			var u := (j + 0.5) / 7.0
			var q: Vector3 = (tops[k] as Vector3).lerp(tops[k + 1], u) - Vector3.UP * sin(u * PI) * 0.7
			var dir: Vector3 = tops[k + 1] - tops[k]
			var f := Build.prism(self, Vector3(0.44, 0.5, 0.03), Build.mat(tints[(k + j) % 4], 0.8, 0.0, 0.0, "cloth"),
				q - Vector3.UP * 0.25, Vector3(180, rad_to_deg(atan2(-dir.z, dir.x)), 0))
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var v0: Vector3 = (tops[k] as Vector3).lerp(tops[k + 1], j / 7.0) - Vector3.UP * sin(j / 7.0 * PI) * 0.7
			var v1: Vector3 = (tops[k] as Vector3).lerp(tops[k + 1], (j + 1) / 7.0) - Vector3.UP * sin((j + 1) / 7.0 * PI) * 0.7
			Build.cyl(self, 0.02, v0.distance_to(v1) + 0.02, post, (v0 + v1) * 0.5, Vector3.ZERO, -1.0,
				5).basis = Basis(Quaternion(Vector3.UP, (v1 - v0).normalized()))
	# A stand of three steps, and people on it who have opinions
	var back := door + PI
	var o := Vector3(sin(back), 0, cos(back))
	var side := o.cross(Vector3.UP)
	var stand := StaticBody3D.new()
	add_child(stand)
	stand.position = _c + o * (_r - 2.6)
	stand.rotation.y = back
	for k in 3:
		Build.box(stand, Vector3(7.4, 0.5 * (k + 1), 0.9), Build.mat(tints[2] if k % 2 else Color(0.95, 0.9, 0.8), 0.7, 0.0, 0.0, "planks"),
			Vector3(0, 0.25 * (k + 1), k * 0.9 - 0.9))
		Build.collider_box(stand, Vector3(7.4, 0.5 * (k + 1), 0.9), Vector3(0, 0.25 * (k + 1), k * 0.9 - 0.9))
	Skyport.lamp(self, _c + side * 4.8 + o * (_r - 2.2))
	Skyport.lamp(self, _c - side * 4.8 + o * (_r - 2.2))
	var sign_at := _c - o * (_r - 1.4) + side * 4.2
	var hold := Build.pivot(self, sign_at, Vector3(0, rad_to_deg(back), 0))
	for x in [-1.2, 1.2]:
		Build.cyl(hold, 0.07, 2.6, post, Vector3(x, 1.3, 0), Vector3.ZERO, -1.0, 8)
	Cottage.board(hold, "KEEP IT UP!", Vector3(0, 2.3, 0), Color(0.16, 0.42, 0.56), "metal", Color(1.0, 0.92, 0.7), 3.8)
	# The windsock tells the truth
	var pole := _c + side * (_r - 1.0) + Vector3.UP * 7.4
	Build.cyl(self, 0.09, 7.4, post, pole - Vector3.UP * 3.7, Vector3.ZERO, 0.06, 10)
	_sock = Build.pivot(self, pole)
	for k in 4:
		Build.cyl(_sock, 0.3 - k * 0.05, 0.5, Build.mat(Color(0.96, 0.4, 0.3) if k % 2 == 0 else Color(0.98, 0.96, 0.9), 0.85, 0.0, 0.0,
			"cloth"), Vector3(0, 0, 0.4 + k * 0.48), Vector3(90, 0, 0), 0.25 - k * 0.05, 12)
	var in_ := _c - o * (_r - 3.4) - side * 2.6
	NPC.create(self, "juno", "Juno", "Referee. Has a whistle", in_, rad_to_deg(back),
		{"skin": Color(0.46, 0.31, 0.24), "hair": Color(0.16, 0.1, 0.1), "hair_style": "bun", "hat": "cap", "outfit": "vest",
		"top": Color(0.96, 0.96, 0.92), "top2": Color(0.12, 0.13, 0.16), "accent": Color(0.96, 0.4, 0.3), "pants": Color(0.2, 0.3, 0.42),
		"scale": 0.8}, _talk)
	var looks := [
		{"skin": Color(0.9, 0.72, 0.58), "hair": Color(0.9, 0.62, 0.28), "hair_style": "long", "outfit": "robe",
		"top": Color(0.95, 0.5, 0.42), "top2": Color(1.0, 0.86, 0.6), "accent": Color(1.0, 0.86, 0.6), "pants": Color(0.4, 0.3, 0.4)},
		{"skin": Color(0.62, 0.44, 0.34), "hair": Color(0.88, 0.88, 0.9), "hair_style": "short", "hat": "ranger", "outfit": "coat",
		"top": Color(0.3, 0.52, 0.5), "top2": Color(0.95, 0.9, 0.78), "accent": Color(0.95, 0.9, 0.78), "pants": Color(0.34, 0.3, 0.28),
		"tash": true},
	]
	var says := [["Higher! No, HIGHER!", "My cousin did forty once. Then it came down on my other cousin."],
		["In my day it was a cannonball.", "It's all in the forehead."]]
	for k in 2:
		var lines: Array = says[k]
		NPC.create(self, "court_%d" % k, ["Mabel", "Old Tun"][k], "Watching",
			_c + o * (_r - 2.3) + side * (2.2 - k * 3.9) + Vector3.UP * (1.0 + 0.0 * k), rad_to_deg(back) + 180.0, looks[k],
			func(): w._talk([[["Mabel", "Old Tun"][k], lines[randi() % 2]]]))

func _talk() -> void:
	if busy:
		return
	var b := int(best("ball"))
	var lines := [["Juno", ["PEEP! Sorry. I just like the whistle.", "Wind's getting up. Good.",
		"%d's your best. %d's what you want. PEEP!" % [b, WANT]][randi() % 3]]]
	if b == 0:
		lines = [["Juno", "PEEP! Rules! There's one rule. It doesn't touch the ground."],
			["Juno", "Stand under it, it bounces off your head. JUMP into it and it goes higher, and that's two points."],
			["Juno", "The ring on the floor is where it's coming down. The wind changes its mind, though. And at fifteen I throw another one in. PEEP!"]]
	lines.append(w._choice([["Throw it up!", start], ["I've only just done my hair.", func(): pass]]))
	w._talk(lines)

func start() -> void:
	busy = true
	points = 0
	_served = 0
	_wind = Vector3.ZERO
	_gust = Vector3.ZERO
	_turn = 7.0
	hud("Get under it. Jump into it for two.")
	say("PEEP!", UI.GOLD, 1.2)
	_serve()

func stop(why := "") -> void:
	busy = false
	hud_off()
	for b in balls:
		(b["node"] as Node).queue_free()
		(b["mark"] as Node).queue_free()
	balls.clear()
	if why != "":
		Game.notify.emit(why, UI.CREAM)

func _serve() -> void:
	_served += 1
	var n := Node3D.new()
	add_child(n)
	var tints := [[Color(0.96, 0.3, 0.32), Color(1.0, 0.98, 0.94), Color(0.2, 0.56, 0.86)],
		[Color(1.0, 0.78, 0.2), Color(1.0, 0.98, 0.94), Color(0.3, 0.7, 0.4)],
		[Color(0.72, 0.4, 0.86), Color(1.0, 0.98, 0.94), Color(1.0, 0.55, 0.3)]][(_served - 1) % 3] as Array
	var st: Array = []
	for t in 3:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append(tool)
	var pt := func(i: int, j: int) -> Vector3:
		var a := i * TAU / 24.0
		var e := j * PI / 12.0
		return Vector3(sin(a) * sin(e), cos(e), cos(a) * sin(e))
	for i in 24:
		var tool: SurfaceTool = st[(i / 4) % 3]
		for j in 12:
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var v: Vector3 = pt.call(q[0], q[1])
				tool.set_normal(v)
				tool.add_vertex(v * BALL)
	for t in 3:
		var m := MeshInstance3D.new()
		m.mesh = (st[t] as SurfaceTool).commit()
		m.material_override = Build.mat(tints[t], 0.25, 0.0)
		n.add_child(m)
	for s in [-1, 1]:
		Build.cyl(n, 0.17, 0.05, Build.mat(Color(1.0, 0.98, 0.94), 0.3), Vector3(0, s * BALL, 0), Vector3.ZERO, -1.0, 16)
	var p := him().global_position
	var toward := Vector3(p.x - _c.x, 0, p.z - _c.z)
	var from := _c + toward * 0.3 + Vector3(randf_range(-3, 3), 9.5, randf_range(-3, 3))
	var mark := Build.torus(self, 0.75, 0.95, Build.glow(tints[0], 2.2), _c)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	balls.append({"node": n, "mark": mark, "at": from, "go": Vector3(0, 1.5, 0), "spin": Vector3(randf_range(-2, 2), 1, randf_range(-2, 2))})
	n.global_position = from
	Sfx.play_at("ui", from, 2.0, 1.8)

func _weight() -> float:
	return lerpf(4.4, 8.6, minf(points / 55.0, 1.0))

func _process(delta: float) -> void:
	_wind = _wind.lerp(_gust, minf(delta * 0.8, 1.0))
	if _sock:
		var blow := _wind if busy else Vector3(0.5, 0, 0.3)
		_sock.rotation.y = lerp_angle(_sock.rotation.y, atan2(blow.x, blow.z), minf(delta * 2.0, 1.0))
		_sock.rotation.x = lerpf(1.1, 0.06, clampf(blow.length() / 1.6, 0.0, 1.0)) + sin(Time.get_ticks_msec() * 0.006) * 0.06
	if not busy or get_tree().paused:
		return
	var p := him().global_position
	if him().dead or Vector2(p.x - _c.x, p.z - _c.z).length() > _r + 5.0:
		stop("Juno has taken her ball home.")
		return
	_fade_words(delta)
	clock("%d / %d" % [points, WANT], UI.GOLD if points >= WANT else UI.CREAM)
	_turn -= delta
	if _turn <= 0.0:
		_turn = randf_range(4.0, 7.0)
		var a := randf() * TAU
		_gust = Vector3(sin(a), 0, cos(a)) * minf(0.35 + points * 0.03, 1.5)
	var g := _weight()
	for b in balls.duplicate():
		var go: Vector3 = b["go"]
		go += (_wind - Vector3.UP * g) * delta
		var at: Vector3 = b["at"] + go * delta
		var flat := Vector3(at.x - _c.x, 0, at.z - _c.z)
		# The bunting catches a high one now and then
		if flat.length() > _r - 2.0 and at.y > _c.y + 2.0 and go.dot(flat) > 0.0:
			go -= flat.normalized() * go.dot(flat.normalized()) * 1.5
		var gap := Vector3(at.x - p.x, 0, at.z - p.z)
		var up := at.y - BALL - p.y
		if gap.length() < 1.45 and up < 1.75 and up > 0.2 and go.y < 1.0:
			var leapt := not him().is_on_floor() and him().velocity.y > -2.5
			go = gap * 1.5 + him().velocity * Vector3(0.3, 0, 0.3) - flat * 0.12
			go.y = sqrt(2.0 * g * (6.6 if leapt else 4.0))
			_hit(at, leapt)
			b["spin"] = Vector3(go.z, 0.4, -go.x) * 1.4
		b["go"] = go
		b["at"] = at
		var n: Node3D = b["node"]
		n.global_position = at
		n.rotation += (b["spin"] as Vector3) * delta
		var fall := maxf(at.y - BALL - _c.y - 1.75, 0.0)
		var time := (go.y + sqrt(maxf(go.y * go.y + 2.0 * g * fall, 0.0))) / g
		var land := at + Vector3(go.x, 0, go.z) * time + _wind * 0.5 * time * time
		var m: Node3D = b["mark"]
		m.global_position = Vector3(land.x, _c.y + 0.1, land.z)
		m.scale = Vector3.ONE * clampf(0.7 + time * 0.55, 0.7, 2.0)
		if at.y - BALL < _c.y and flat.length() < _r or at.y < _c.y - 3.0:
			_drop(b)
	if balls.is_empty():
		_finish()

func _hit(at: Vector3, leapt: bool) -> void:
	var before := points
	points += 2 if leapt else 1
	Sfx.play_at("jax_jump_spring", at, -2.0, 0.75 + minf(points, 40) * 0.015)
	FX.ring(at - Vector3.UP * BALL, Color(1.0, 0.95, 0.8), 1.4, 0.25)
	if leapt:
		say("Up!  +2", UI.GOLD, 0.5)
	for g in [15, 36]:
		if before < g and points >= g:
			say("PEEP!  Another one!", UI.ORANGE, 1.4)
			_serve.call_deferred()
	if before < WANT and points >= WANT:
		say("%d!  Keep going!" % WANT, UI.GOLD, 1.4)

func _drop(b: Dictionary) -> void:
	balls.erase(b)
	(b["mark"] as Node).queue_free()
	var n: Node3D = b["node"]
	var at: Vector3 = b["at"]
	if at.y > _c.y - 1.5:
		FX.dust(at - Vector3.UP * BALL * 0.8, 10, 0.9, Color(0.95, 0.9, 0.8, 0.6), 2.4)
		Sfx.play_at("hit", at, -4.0, 0.5)
		var t := n.create_tween()
		t.tween_property(n, "scale", Vector3(1.5, 0.12, 1.5), 0.35).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.7)
		t.tween_callback(n.queue_free)
	else:
		n.queue_free()
		Game.notify.emit("Mind out below!", UI.ORANGE)

func _finish() -> void:
	var record := keep("ball", points)
	var pay := points * 3
	var first := false
	if points >= WANT:
		first = prize("ball", 330, 40 + pay)
		pay = 330 if first else 40 + pay
	else:
		Game.add_credits(pay)
	stop("%d points.%s  +%d credits" % [points, "  Your best yet!" if record and points > 1 else "", pay])
	if first:
		w._talk([["Juno", "PEEP PEEP PEEEEEP! %d! That's a Court record! I've only been keeping them since Tuesday, but it IS." % points],
			["Pip", "I had a go while you weren't looking. It's bigger than me, Jax. It's a LOT bigger than me."]])
