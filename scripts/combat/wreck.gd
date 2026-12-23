class_name Wreck
extends Node3D
## A robot coming apart: its own arms, legs, rotors and shell fly off, bounce, roll to a stop and shrink away.

const LIMIT := 4               # wrecks lying about at once
const REST := 1.6              # how long the pieces lie there
const DROP := ["eye", "heart"] # lights go out rather than fly

static var _live := 0

var _bits: Array[Dictionary] = []
var _t := 0.0

## Takes `model` to pieces where it stands. `away` is the way it was knocked, `power` how hard. The model itself is left empty.
static func burst(level: Node, model: Node3D, away: Vector3, power := 6.0) -> bool:
	if _live >= LIMIT or level == null or not model.is_inside_tree():
		return false
	var w := Wreck.new()
	level.add_child(w)
	w.global_position = model.global_position
	_live += 1
	var middle := model.global_position + Vector3.UP * 0.7
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.name in DROP or not m.is_visible_in_tree() or m.mesh == null or w._bits.size() >= 8:
			continue
		var at := m.global_transform
		var centre: Vector3 = at * m.get_aabb().get_center()
		var hold := Node3D.new()
		w.add_child(hold)
		hold.global_position = centre
		var kids := m.get_children()
		for k in kids:
			if k is MeshInstance3D and k.name not in DROP:
				var kt: Transform3D = k.global_transform
				m.remove_child(k)
				model.add_child(k)
				k.global_transform = kt
		m.get_parent().remove_child(m)
		hold.add_child(m)
		m.global_transform = at
		var out := (centre - middle) * Vector3(1, 0.4, 1)
		out = out.normalized() if out.length() > 0.05 else Vector3.UP
		var box := m.get_aabb().size * at.basis.get_scale().abs()
		var big := clampf(box.length(), 0.3, 3.0)
		w._bits.append({"n": hold, "v": (out * power * randf_range(0.6, 1.0) + away * power * 0.7) / (0.7 + big * 0.35) + Vector3.UP * randf_range(4.5, 7.5),
			"s": Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 13.0 / (0.6 + big * 0.5),
			"r": clampf(minf(box.x, minf(box.y, box.z)) * 0.42, 0.06, 0.8), "f": -INF, "hits": 0})
	if w._bits.is_empty():
		w.queue_free()
		return false
	return true

func _exit_tree() -> void:
	_live = maxi(0, _live - 1)

func _physics_process(delta: float) -> void:
	_t += delta
	var space := get_world_3d().direct_space_state
	for b in _bits:
		var n: Node3D = b["n"]
		if b["hits"] >= 5:
			continue
		var v: Vector3 = b["v"]
		v.y -= 21.0 * delta
		var step := v * delta
		if v.y < 0.0:
			var q := PhysicsRayQueryParameters3D.create(n.global_position + Vector3.UP * 0.3, n.global_position + step + Vector3.DOWN * float(b["r"]), 1)
			var hit := space.intersect_ray(q)
			if hit:
				b["hits"] += 1
				var hard := -v.y
				var up: Vector3 = hit["normal"]
				v = v.bounce(up.normalized() if up.length() > 0.1 else Vector3.UP) * Vector3(0.62, 0.42, 0.62)
				b["s"] = b["s"] * 0.6
				n.global_position = hit["position"] + Vector3.UP * float(b["r"])
				step = Vector3.ZERO
				if hard > 5.0:
					FX.dust(hit["position"], 2, 0.35)
					FX.sparks(hit["position"], Color(1.0, 0.75, 0.35), 3, 3.0)
				if b["hits"] == 1:
					Sfx.play_at("foot_metal", hit["position"], -9.0, randf_range(0.8, 1.2))
				if v.length() < 1.0:
					b["hits"] = 5
		b["v"] = v
		n.global_position += step
		var s: Vector3 = b["s"]
		if s.length() > 0.05:
			n.global_rotate(s.normalized(), s.length() * delta)
	var k := clampf((_t - REST) / 0.45, 0.0, 1.0)
	if k > 0.0:
		for b in _bits:
			b["n"].scale = Vector3.ONE * maxf(1.0 - k * k, 0.01)
	if k >= 1.0:
		queue_free()
