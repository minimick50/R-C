class_name Traffic
extends Node3D
## Life on the roads: trucks, a mail coach, a snowcat, wagons drawn by woollies. Each goes up its own stretch of road, keeping
## to its right, round in a circle at the end and back down the other side; it stops a while before it turns, gives way to people, and has something to say if Jax stands in front of it.

## What there is: [model, scale, its box (wide, high, long), metres a second, drawn by a woolly]
const KINDS := {
	"truck": ["dress/hover_truck", 1.15, Vector3(2.3, 1.7, 3.5), 5.0, false],
	"wagon": ["outlands/bow_wagon", 0.92, Vector3(2.6, 3.3, 4.9), 2.6, true],
	"snowcat": ["outlands/snowcat", 0.8, Vector3(2.9, 2.6, 4.8), 3.6, false],
	"coach": ["outlands/mail_coach", 0.55, Vector3(2.4, 2.8, 5.4), 4.4, false],
}

## Who is on which road: [kind, colour, the way it goes, how far along it starts]
const ROUNDS := {
	"verdance": [["truck", Color(0.3, 0.5, 0.3), [Vector2(-3, 108), Vector2(6, 92), Vector2(5, 81)], 0.3]],
	"tessaly": [["snowcat", Color(0.9, 0.45, 0.14), [Vector2(-6, 118), Vector2(-14, 104), Vector2(-20, 96)], 0.2]],
	"solenne": [["truck", Color(0.85, 0.55, 0.2), [Vector2(75, 71), Vector2(80, 72), Vector2(92, 74)], 0.5]],
	"embrys": [["truck", Color(0.8, 0.36, 0.14), [Vector2(-108, 133), Vector2(-96, 124), Vector2(-87, 117)], 0.3],
	["truck", Color(0.36, 0.4, 0.46), [Vector2(-26, 90), Vector2(0, 90), Vector2(40, 96), Vector2(60, 100)], 0.6]],
	"oriel": [["truck", Color(0.86, 0.88, 0.86), [Vector2(-114, 130), Vector2(-104, 124), Vector2(-90, 117)], 0.4],
	["truck", Color(0.2, 0.52, 0.54), [Vector2(-33, 78), Vector2(-14, 62), Vector2(10, 40)], 0.6]],
	"kaldra": [["truck", Color(0.7, 0.4, 0.22), [Vector2(-126, 125), Vector2(-112, 120), Vector2(-94, 117)], 0.3],
	["truck", Color(0.46, 0.5, 0.56), [Vector2(-14, 92), Vector2(20, 96), Vector2(60, 100), Vector2(82, 103)], 0.5]],
	"meridian": [["wagon", Color(0.24, 0.4, 0.5), [Vector2(-12, 98), Vector2(20, 100), Vector2(60, 105)], 0.6]],
	"haven": [["truck", Color(0.92, 0.5, 0.14), [Vector2(-126, 136), Vector2(-108, 126), Vector2(-92, 118)], 0.3],
	["wagon", Color(0.32, 0.46, 0.28), [Vector2(-74, 27), Vector2(-96, 24), Vector2(-103, 24)], 0.5]],
	"vesper": [["truck", Color(0.86, 0.7, 0.24), [Vector2(-58, 85), Vector2(-40, 100), Vector2(-26, 111)], 0.4],
	["wagon", Color(0.3, 0.42, 0.56), [Vector2(10, 40), Vector2(40, 40), Vector2(64, 40)], 0.4]],
	"farthing": [["coach", Color(0.66, 0.16, 0.14), [Vector2(-122, 122), Vector2(-114, 114)], 0.2],
	["truck", Color(0.7, 0.18, 0.16), [Vector2(-70, 94), Vector2(-52, 96), Vector2(-24, 110)], 0.5]],
	"jubilee": [["truck", Color(0.3, 0.62, 0.66), [Vector2(-22, 58), Vector2(30, 50), Vector2(60, 43)], 0.5]],
}

const MUTTER := ["After you.", "No rush. It's only the post.", "Lovely spot to stand.", "I'll just wait here, then.",
	"The woolly's looking at you.", "Is it a parade?", "Take your time. I've got a flask."]

static func add_to(scene: Node) -> void:
	if scene == null or not ("player" in scene) or not ROUNDS.has(Game.location) or scene.has_node("Traffic"):
		return
	var t := Traffic.new()
	t.name = "Traffic"
	scene.add_child(t)
	for r in ROUNDS[Game.location]:
		Cart.make(t, r)

class Cart extends AnimatableBody3D:
	const KEEP := 1.45               # how far to the right of the middle of the road it stays
	const ROUND := 3.1               # how wide it swings to turn
	var road := Curve3D.new()        # there and back, one closed loop
	var long := 0.0
	var at := 0.0
	var stops: Array[float] = []
	var box := Vector3.ONE
	var top := 4.0
	var _v := 0.0
	var _pause := 0.0
	var _look := 0
	var _shut := false               # somebody is in the way
	var _held := 0.0                 # how long it has been Jax
	var _said := 0.0
	var _patience := 6.0             # how much longer it waits for anybody who is not Jax
	var _t := 0.0
	var _woolly := {}
	var _sign: Label3D
	var _player: Player
	var _skin: Node3D

	static func make(parent: Node3D, r: Array) -> Cart:
		var k: Array = KINDS[r[0]]
		var c := Cart.new()
		c.sync_to_physics = false
		parent.add_child(c)
		c.add_to_group("traffic")
		c.box = k[2]
		c.top = k[3]
		c._lay(r[2])
		c.at = c.long * float(r[3]) * 0.5
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = c.box
		cs.shape = shape
		cs.position.y = c.box.y * 0.5 + 0.25
		c.add_child(cs)
		var paint: Color = r[1]
		c._skin = Models.place(c, k[0], Vector3.ZERO, 0.0, k[1], {"paint_body": paint, "paint_red": paint, "paint_orange": paint,
			"canvas_sail": Color(0.92, 0.87, 0.74)})
		if k[4]:
			var w := Models.place(c, "outlands/woolly", Vector3(0, 0, c.box.z * 0.5 + 1.5), 0.0, 1.05,
				{"canvas_sail": [Color(0.96, 0.94, 0.9), Color(0.72, 0.6, 0.48), Color(0.5, 0.46, 0.46)].pick_random()})
			for part in ["head", "legs_a", "legs_b"]:
				c._woolly[part] = w.find_child(part, true, false)
			for side in [-0.62, 0.62]:
				Build.cyl(c, 0.05, 2.7, Structures.m_wood_dark(), Vector3(side, 0.98, c.box.z * 0.5 + 0.95), Vector3(86, 0, 0), -1.0, 8)
			Build.box(c, Vector3(1.5, 0.12, 0.8), Structures.m_wood_dark(), Vector3(0, 0.98, c.box.z * 0.5 + 0.02))
			# Somebody on the step with the reins
			var who := Humanoid.new()
			c.add_child(who)
			who.build({"skin": [Color(0.86, 0.7, 0.58), Color(0.55, 0.38, 0.28), Color(0.7, 0.5, 0.38)].pick_random(),
				"hair": Color(0.2, 0.14, 0.1), "top": paint.lerp(Color(0.8, 0.7, 0.5), 0.4), "accent": Color(0.7, 0.55, 0.3),
				"bottom": Color(0.3, 0.25, 0.2), "hair_style": "short", "hat": "cap"})
			who.position = Vector3(0, 1.04, c.box.z * 0.5 + 0.05)
			who.scale = Vector3.ONE * 0.9
		else:
			Build.light(c, Vector3(0, 1.0, c.box.z * 0.5 + 0.9), Color(1.0, 0.86, 0.6), 1.2, 6.0)
		c._sign = Build.label(c, "", Vector3(0, c.box.y + 1.1, 0), Color(1.0, 0.95, 0.82), 44)
		c._sign.visible = false
		c._place()
		return c

	func _lay(way: Array) -> void:
		var mid := Curve2D.new()
		mid.bake_interval = 0.5
		for i in way.size():
			var h: Vector2 = (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]) / 6.0
			mid.add_point(way[i], -h, h)
		var far := mid.get_baked_length()
		var loop: Array[Vector2] = []
		var ends: Array[int] = []
		for half in 2:
			var n := maxi(int(far / 4.0), 2)
			for i in n + 1:
				var d := far * float(i) / n
				if half == 1:
					d = far - d
				var f := (mid.sample_baked(minf(d + 0.6, far)) - mid.sample_baked(maxf(d - 0.6, 0.0))).normalized() * (1.0 if half == 0 else -1.0)
				loop.append(mid.sample_baked(d) + Vector2(-f.y, f.x) * KEEP)
				if i == n:
					ends.append(loop.size() - 1)
					var heart := mid.sample_baked(d) + f * (ROUND + 1.2)
					for turn in [95.0, 50.0, 0.0, -50.0, -95.0]:
						loop.append(heart + (f * cos(deg_to_rad(turn)) + Vector2(-f.y, f.x) * sin(deg_to_rad(turn))) * ROUND)
		road.bake_interval = 0.4
		for i in loop.size() + 1:
			var a := loop[posmod(i - 1, loop.size())]
			var b := loop[(i + 1) % loop.size()]
			var o := loop[i % loop.size()]
			var t := (b - a).normalized()
			var back := o.distance_to(a) / 3.0
			var on := o.distance_to(b) / 3.0
			road.add_point(Vector3(o.x, 0, o.y), Vector3(-t.x, 0, -t.y) * back, Vector3(t.x, 0, t.y) * on)
		long = road.get_baked_length()
		for e in ends:
			stops.append(road.get_closest_offset(Vector3(loop[e].x, 0, loop[e].y)))

	func way(offset: float) -> Vector3:
		return road.sample_baked(fposmod(offset, long), true)

	func _physics_process(delta: float) -> void:
		if _player == null:
			_player = get_tree().get_first_node_in_group("player") as Player
			return
		if global_position.distance_squared_to(_player.global_position) > 32000.0:
			return
		_t += delta
		_said = maxf(0.0, _said - delta)
		_sign.visible = _said > 3.5
		_look -= 1
		if _look <= 0:
			_look = 6
			var me := _in_front(_player.global_position)
			var them := not me and _others()
			_patience = clampf(_patience + (-0.1 if them else 0.05), -4.0, 6.0)
			if _patience <= -4.0:
				_patience = 6.0
			_shut = me or (them and _patience > 0.0)
		_pause = maxf(0.0, _pause - delta)
		_held = _held + delta if _shut and _in_front(_player.global_position) else 0.0
		if _held > 1.4 and _said <= 0.0:
			_said = 7.0
			_sign.text = MUTTER.pick_random() if not _woolly.is_empty() else ["Beep.", "Beep beep.", "After you.", "It is a road, you know."].pick_random()
			Sfx.play_at("pip_chirp", global_position + Vector3.UP, -4.0, 0.55 if not _woolly.is_empty() else 0.7)
		var bend := (way(at + 4.0) - way(at + 2.0)).normalized().dot((way(at) - way(at - 2.0)).normalized())
		_v = move_toward(_v, 0.0 if _shut or _pause > 0.0 else top * lerpf(0.4, 1.0, clampf((bend - 0.6) / 0.38, 0.0, 1.0)), delta * (9.0 if _shut else 2.4))
		var was := at
		at = fposmod(at + _v * delta, long)
		for e in stops:
			if was < e and at >= e:
				_pause = 5.0
		_place()

	func _place() -> void:
		var f := way(at + box.z * 0.34)
		var b := way(at - box.z * 0.34)
		f.y = Terrain.height_at(f.x, f.z)
		b.y = Terrain.height_at(b.x, b.z)
		var go := f - b
		rotation = Vector3(-atan2(go.y, Vector2(go.x, go.z).length()), atan2(go.x, go.z), 0)
		global_position = (f + b) * 0.5
		_skin.position.y = absf(sin(_t * 5.0)) * 0.025 * minf(_v, 3.0)
		if not _woolly.is_empty() and _woolly["legs_a"]:
			var s := sin(_t * 9.0) * minf(_v / 2.6, 1.0) * 0.5
			(_woolly["legs_a"] as Node3D).rotation.x = s
			(_woolly["legs_b"] as Node3D).rotation.x = -s
			(_woolly["head"] as Node3D).rotation.x = sin(_t * 1.7) * 0.12

	func _in_front(p: Vector3) -> bool:
		var q := to_local(p)
		var nose := box.z * 0.5 + (2.8 if not _woolly.is_empty() else 0.0)
		return q.z > 0.0 and q.z < nose + 3.4 and absf(q.x) < box.x * 0.5 + 0.8 and absf(q.y) < 3.0

	func _others() -> bool:
		for g in ["npc", "traffic", "enemy"]:
			for n in get_tree().get_nodes_in_group(g):
				if n != self and _in_front((n as Node3D).global_position):
					return true
		return false
