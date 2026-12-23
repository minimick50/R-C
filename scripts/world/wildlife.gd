class_name Wildlife
extends Node3D
## Animals that live in the background: flocks that wheel overhead and burst off the ground, hoppers and crabs that bolt
## when Jax comes near, and glow-flies that drift about. They can't be hurt and never get in the way.

## kind: [groups, how many in each, size, colours]
const LIVES := {
	"verdance": {"bird": [4, 6, 1.0, {"feather_a": Color(0.2, 0.55, 0.85)}], "hopper": [7, 3, 1.0, {}],
	"flutter": [9, 4, 1.0, {"glow_cool": Color(1.0, 0.75, 0.3)}]},
	"halcyon": {"bird": [6, 6, 0.9, {"feather_a": Color(0.75, 0.76, 0.8)}]},
	"tessaly": {"bird": [3, 5, 1.1, {"feather_a": Color(0.92, 0.95, 1.0)}],
	"hopper": [6, 3, 1.1, {"skin_a": Color(0.92, 0.95, 1.0), "skin_b": Color(1, 1, 1)}]},
	"solenne": {"bird": [4, 4, 1.7, {"feather_a": Color(0.25, 0.18, 0.16), "feather_b": Color(0.8, 0.7, 0.6)}],
	"hopper": [6, 2, 0.9, {"skin_a": Color(0.86, 0.6, 0.36)}]},
	"embrys": {"crab": [9, 3, 1.3, {"chitin_a": Color(0.2, 0.16, 0.18), "skin_b": Color(1.0, 0.45, 0.15)}],
	"flutter": [8, 5, 0.9, {"glow_cool": Color(1.0, 0.45, 0.12)}]},
	"oriel": {"crab": [10, 3, 1.2, {}], "bird": [5, 6, 1.2, {"feather_a": Color(0.95, 0.95, 0.95)}]},
	"kaldra": {"hopper": [6, 2, 1.1, {"skin_a": Color(0.66, 0.36, 0.24)}], "bird": [4, 5, 1.2, {"feather_a": Color(0.75, 0.3, 0.2)}]},
	"meridian": {"flutter": [16, 5, 1.3, {"glow_cool": Color(0.7, 0.55, 1.0)}],
	"hopper": [6, 3, 1.0, {"skin_a": Color(0.5, 0.45, 0.7), "skin_b": Color(0.8, 0.8, 0.98)}]},
	"seren": {"flutter": [12, 4, 1.4, {"glow_cool": Color(1.0, 0.85, 0.5)}], "bird": [5, 6, 1.0, {"feather_a": Color(1.0, 0.8, 0.4)}],
	"hopper": [5, 3, 1.0, {"skin_a": Color(0.95, 0.9, 0.8)}]},
	"haven": {"bird": [5, 6, 1.0, {"feather_a": Color(0.7, 0.3, 0.25)}], "hopper": [8, 3, 1.0, {}],
	"flutter": [8, 4, 1.0, {"glow_cool": Color(0.6, 0.9, 1.0)}]},
	"vesper": {"bird": [5, 5, 1.3, {"feather_a": Color(0.35, 0.36, 0.42)}], "crab": [5, 2, 1.2, {"chitin_a": Color(0.4, 0.4, 0.46)}]},
	"jubilee": {"flutter": [14, 5, 1.2, {"glow_cool": Color(1.0, 0.7, 0.45)}], "bird": [4, 6, 1.0, {"feather_a": Color(0.95, 0.95, 0.98)}],
	"hopper": [6, 3, 1.0, {"skin_a": Color(0.95, 0.75, 0.85)}]},
	"farthing": {"bird": [7, 7, 1.2, {"feather_a": Color(0.96, 0.92, 0.82), "feather_b": Color(1, 1, 1),
	"paint_body": Color(0.85, 0.3, 0.2)}], "hopper": [7, 3, 1.0, {"skin_a": Color(0.8, 0.45, 0.25)}],
	"flutter": [7, 4, 1.4, {"glow_cool": Color(1.0, 0.9, 0.75)}]},
}

const NEAR := 75.0

var world := ""
var groups: Array = []        # {kind, home, up, beasts: [{node, wl, wr, at, vel, t, phase, hop}]}
var _player: Node3D
var _t := 0.0
var _rng := RandomNumberGenerator.new()

static func add_to(scene: Node, w: String) -> void:
	if not LIVES.has(w) or scene.has_node("Wildlife"):
		return
	var n := Wildlife.new()
	n.name = "Wildlife"
	n.world = w
	scene.add_child(n)

func _ready() -> void:
	_rng.seed = hash("wild" + world)
	for i in 6:
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	_player = get_tree().get_first_node_in_group("player")
	var share: float = [0.5, 0.8, 1.0][Game.quality]
	for kind in LIVES[world]:
		var l: Array = LIVES[world][kind]
		for g in int(ceil(int(l[0]) * share)):
			var home := _home(kind)
			if home == Vector3.INF:
				continue
			var set_ := {"kind": kind, "home": home, "up": kind == "bird" and g % 2 == 0, "t": _rng.randf() * 20.0, "beasts": []}
			for i in int(l[1]):
				var n := Models.place(self, "dress/" + kind, home, _rng.randf() * 360.0, float(l[2]) * _rng.randf_range(0.8, 1.2), l[3],
					{"shadow": kind in ["hopper", "crab"]})
				for m in Surf.meshes(n):
					(m as GeometryInstance3D).visibility_range_end = 130.0 if kind == "bird" else 55.0
				var a := _rng.randf() * TAU
				var spot := home + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.6, 3.5)
				if kind != "flutter":
					spot.y = _floor(spot, home.y)
				n.position = spot
				var left: Node3D = n.find_child("wing_l" if kind in ["bird", "flutter"] else "leg_l", true, false)
				var right: Node3D = n.find_child("wing_r" if kind in ["bird", "flutter"] else "leg_r", true, false)
				set_["beasts"].append({"node": n, "l": left, "r": right, "from": spot, "to": spot, "k": 1.0,
					"wait": _rng.randf_range(0.3, 4.0), "phase": _rng.randf() * TAU, "scale": n.scale.x})
			groups.append(set_)
		await get_tree().process_frame
		if not is_inside_tree():
			return

func _floor(p: Vector3, or_: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 5.0, p + Vector3.DOWN * 6.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if not hit.is_empty() else or_

func _home(kind: String) -> Vector3:
	var space := get_world_3d().direct_space_state
	for k in 40:
		var x := _rng.randf_range(-150, 150)
		var z := _rng.randf_range(-150, 150)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 120, z), Vector3(x, -30, z), 1))
		if hit.is_empty() or hit.normal.y < 0.9:
			continue
		var p: Vector3 = hit.position
		if world != "halcyon":
			var h := Terrain.height_at(x, z)
			if absf(p.y - h) > 0.5 or (Terrain.water_level > -50.0 and h < Terrain.water_level + (0.3 if kind == "crab" else 0.8)):
				continue
		return p
	return Vector3.INF

func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	_t += delta
	var here := _player.global_position
	for g in groups:
		var d: float = (g["home"] as Vector3).distance_to(here)
		if d > (150.0 if g["kind"] == "bird" else NEAR):
			continue
		match g["kind"]:
			"bird": _birds(g, here, delta)
			"flutter": _flutters(g)
			_: _ground_folk(g, here, delta)

func _birds(g: Dictionary, here: Vector3, delta: float) -> void:
	g["t"] += delta
	var home: Vector3 = g["home"]
	# A flock feeds on the ground until somebody comes, wheels about, and settles again when it is quiet
	if not g["up"] and home.distance_to(here) < 13.0:
		g["up"] = true
		g["t"] = 0.0
		Sfx.play_at("jax_dash", home, -10.0, 1.7)
	elif g["up"] and g["t"] > 26.0 and home.distance_to(here) > 26.0:
		g["up"] = false
		g["t"] = 0.0
	var i := 0
	for b in g["beasts"]:
		var n: Node3D = b["node"]
		i += 1
		if g["up"]:
			var a: float = _t * 0.42 + i * 0.32 + b["phase"] * 0.12
			var r := 17.0 + 3.0 * sin(b["phase"] + _t * 0.3)
			var want := home + Vector3(cos(a) * r, 15.0 + sin(a * 2.0 + b["phase"]) * 2.5 + i * 0.4, sin(a) * r)
			var before := n.global_position
			n.global_position = before.lerp(want, clampf(delta * 1.4, 0.0, 1.0))
			var v := n.global_position - before
			if v.length() > 0.002:
				n.look_at(n.global_position - v, Vector3.UP)
				n.scale = Vector3.ONE * float(b["scale"])
			var flap := sin(_t * 13.0 + b["phase"]) * (0.75 if sin(_t * 0.8 + b["phase"]) > -0.3 else 0.12)
			(b["l"] as Node3D).rotation = Vector3(0, 0, flap)
			(b["r"] as Node3D).rotation = Vector3(0, 0, -flap)
			_wings(b, 1.0)
		else:
			var spot: Vector3 = b["from"]
			if n.global_position.distance_to(spot) > 0.15:
				n.global_position = n.global_position.lerp(spot, clampf(delta * 1.2, 0.0, 1.0)).move_toward(spot, delta)
				var flap := sin(_t * 15.0 + b["phase"]) * 0.8
				(b["l"] as Node3D).rotation.z = flap
				(b["r"] as Node3D).rotation.z = -flap
			else:
				# Wings tucked along the back
				(b["l"] as Node3D).rotation = Vector3(0.12, 1.42, 0.12)
				(b["r"] as Node3D).rotation = Vector3(0.12, -1.42, -0.12)
				_wings(b, 0.62)
				n.global_position = spot + Vector3.UP * 0.16
				n.rotation = Vector3(0.5 if sin(_t * 2.6 + b["phase"] * 3.0) > 0.45 else -0.18, b["phase"], 0)
				n.scale = Vector3.ONE * float(b["scale"])
				continue
			(b["l"] as Node3D).rotation = Vector3(0, 0, (b["l"] as Node3D).rotation.z)
			(b["r"] as Node3D).rotation = Vector3(0, 0, (b["r"] as Node3D).rotation.z)
			_wings(b, 1.0)

func _wings(b: Dictionary, spread: float) -> void:
	(b["l"] as Node3D).scale = Vector3(spread, 1, spread)
	(b["r"] as Node3D).scale = Vector3(spread, 1, spread)

func _flutters(g: Dictionary) -> void:
	var home: Vector3 = g["home"]
	for b in g["beasts"]:
		var n: Node3D = b["node"]
		var p: float = b["phase"]
		var a := _t * 0.5 + p * 3.0
		var at := home + Vector3(sin(a * 0.9 + p) * 3.2, 1.3 + sin(a * 1.7 + p * 2.0) * 0.7, cos(a * 0.7 + p * 1.3) * 3.2)
		var v := at - n.position
		n.position = at
		if v.length() > 0.001:
			n.rotation.y = atan2(v.x, v.z)
		var f := absf(sin(_t * 11.0 + p)) * 1.1 + 0.1
		(b["l"] as Node3D).rotation.z = f
		(b["r"] as Node3D).rotation.z = -f

func _ground_folk(g: Dictionary, here: Vector3, delta: float) -> void:
	var crab: bool = g["kind"] == "crab"
	for b in g["beasts"]:
		var n: Node3D = b["node"]
		var gap := n.global_position.distance_to(here)
		var scared := gap < 7.5
		if b["k"] >= 1.0:
			b["wait"] -= delta * (9.0 if scared else 1.0)
			if b["wait"] <= 0.0:
				var from := n.global_position
				var dir := Vector3(_rng.randfn(), 0, _rng.randfn()).normalized()
				if scared:
					dir = ((from - here) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, _rng.randf_range(-0.7, 0.7))
				elif from.distance_to(g["home"]) > 9.0:
					dir = (((g["home"] as Vector3) - from) * Vector3(1, 0, 1)).normalized()
				var to := from + dir * (_rng.randf_range(1.8, 2.8) if scared else _rng.randf_range(0.5, 1.4))
				to.y = _floor(to, from.y)
				b["wait"] = _rng.randf_range(0.05, 0.2) if scared else _rng.randf_range(0.5, 4.5)
				# Never over an edge, up a wall or into the sea
				if absf(to.y - from.y) > 1.1 or (Terrain.water_level > -50.0 and world != "halcyon" and to.y < Terrain.water_level + 0.15):
					continue
				b["from"] = from
				b["to"] = to
				b["k"] = 0.0
				b["fast"] = scared
				if dir.length() > 0.1:
					n.rotation.y = atan2(dir.x, dir.z) + (PI * 0.5 if crab else 0.0)
		else:
			b["k"] = minf(1.0, b["k"] + delta * (3.6 if b["fast"] else 2.2))
			var k: float = b["k"]
			var p: Vector3 = (b["from"] as Vector3).lerp(b["to"], k)
			if crab:
				(b["l"] as Node3D).rotation.y = sin(_t * 34.0) * 0.4
				(b["r"] as Node3D).rotation.y = -sin(_t * 34.0) * 0.4
			else:
				p.y += sin(k * PI) * (0.75 if b["fast"] else 0.35)
				n.rotation.x = lerpf(-0.35, 0.35, k) if k < 1.0 else 0.0
				(b["l"] as Node3D).rotation.x = sin(k * PI) * 1.1
				(b["r"] as Node3D).rotation.x = sin(k * PI) * 1.1
			n.global_position = p
