extends RefCounted
## Flat faces of two different colours that lie in the same plane and overlap: which of them shows is a matter of chance, and it flickers as one
## walks by. Looks at everything made of boards (Build.box), before it is joined. CC_WORLD=list. Prints the largest, by who made them.
## CC_IN=undermail or cabin: in the sorting station under that world, or aboard the ship.
const NEAR := 0.0025
func run(L) -> void:
	L.get_viewport().disable_3d = true
	Weld.wait = true
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 6.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		await L.wait(4.0)
		var inside := OS.get_environment("CC_IN")
		var from: Node = w
		if inside == "undermail":
			for n in w.get_children():
				if n is Undermail: from = n
			from.enter()
			await L.wait(4.0)
			await L.skip()
			from = from.vault
		elif inside == "cabin":
			w.player.global_position = (w.markers["ship_hatch"] as Node3D).global_position + Vector3(-3, 0.3, 0)
			await L.wait(0.3)
			w.get_node("Cabin").enter()
			await L.wait(3.0)
			from = w.get_node("Cabin").room
		var faces := []
		var solids := {}
		var bins := {}
		for m: MeshInstance3D in from.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.is_visible_in_tree() or not (m.mesh is BoxMesh or m.mesh.has_meta("box")) or m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
			var mat := m.get_active_material(0)
			if mat is BaseMaterial3D and mat.transparency != 0 or mat is ShaderMaterial and mat.shader.resource_path.get_file() in ["shield.gdshader", "water.gdshader"]: continue
			var box := m.mesh.get_aabb()
			var t := m.global_transform * Transform3D(Basis.from_scale(box.size * 0.5), box.get_center())
			var wide := t * AABB(-Vector3.ONE, Vector3.ONE * 2.0)
			for x in range(int(floor(wide.position.x / 6.0)), int(floor(wide.end.x / 6.0)) + 1):
				for z in range(int(floor(wide.position.z / 6.0)), int(floor(wide.end.z / 6.0)) + 1):
					var c := Vector2i(x, z)
					if not solids.has(c): solids[c] = []
					solids[c].append(t)
			for a in 3:
				for s in [-1.0, 1.0]:
					var n: Vector3 = (t.basis[a] * s).normalized()
					if n.y < -0.7: continue
					var mid: Vector3 = t.origin + t.basis[a] * s
					var f := {"n": n, "d": n.dot(mid), "at": mid, "u": t.basis[(a + 1) % 3], "v": t.basis[(a + 2) % 3], "mat": mat, "m": m, "t": t}
					faces.append(f)
					var r: float = f["u"].length() + f["v"].length()
					for q in {Vector3i((mid / 8.0).floor()): 1, Vector3i(((mid + Vector3.ONE * minf(r, 4.0)) / 8.0).floor()): 1, Vector3i(((mid - Vector3.ONE * minf(r, 4.0)) / 8.0).floor()): 1}:
						var key := [q, Vector3i((n * 20.0).round())]
						if not bins.has(key): bins[key] = []
						bins[key].append(f)
		var done := {}
		var found := []
		for key in bins:
			var list: Array = bins[key]
			for i in list.size():
				for j in range(i + 1, list.size()):
					var a: Dictionary = list[i]
					var b: Dictionary = list[j]
					if a["mat"] == b["mat"] or absf(a["d"] - b["d"]) > NEAR or a["n"].dot(b["n"]) < 0.9998: continue
					if absf(a["n"].dot(b["at"] - a["at"])) > NEAR: continue
					var pair := [a["m"].get_instance_id(), b["m"].get_instance_id()]
					if done.has(pair) or done.has([pair[1], pair[0]]): continue
					var e1: Vector3 = a["u"].normalized()
					var e2: Vector3 = a["n"].cross(e1)
					var both := Geometry2D.intersect_polygons(_quad(a, a["at"], e1, e2), _quad(b, a["at"], e1, e2))
					if both.is_empty(): continue
					var big := 0.0
					var spot := Vector2.ZERO
					var poly: PackedVector2Array = both[0]
					for k in poly.size():
						big += poly[k].cross(poly[(k + 1) % poly.size()]) * 0.5
						spot += poly[k] / poly.size()
					big = absf(big)
					if big < 0.02: continue
					# Not where nobody can see it: under the ground, or inside something else
					var seen := 0
					for s in [Vector2.ZERO, 0.8, -0.8]:
						var p2: Vector2 = spot if s is Vector2 else spot.lerp(poly[0] if s > 0.0 else poly[poly.size() / 2], 0.8)
						var p: Vector3 = a["at"] + e1 * p2.x + e2 * p2.y + a["n"] * 0.012
						if inside != "":
							pass
						elif w.has_method("ground_y") and p.y < w.ground_y(p.x, p.z): continue
						if inside == "" and p.y < Terrain.height_at(p.x, p.z) and not id in ["halcyon", "seren"]: continue
						var hid := false
						for t: Transform3D in solids.get(Vector2i(int(floor(p.x / 6.0)), int(floor(p.z / 6.0))), []):
							var l := t.affine_inverse() * p
							if absf(l.x) < 1.0 and absf(l.y) < 1.0 and absf(l.z) < 1.0:
								hid = true
								break
						if not hid: seen += 1
					if seen == 0: continue
					done[pair] = true
					found.append([big, a, b, a["at"] + e1 * spot.x + e2 * spot.y])
		found.sort_custom(func(x, y): return x[0] > y[0])
		var by := {}
		for f in found:
			var who := _who(f[1]["m"], w)
			if not by.has(who): by[who] = [0, 0.0, []]
			by[who][0] += 1
			by[who][1] += f[0]
			by[who][2].append(f)
		print("SHIMMER %s: %d pairs of faces share a plane" % [id, found.size()])
		var keys := by.keys()
		keys.sort_custom(func(x, y): return by[x][1] > by[y][1])
		for k in keys.slice(0, 12):
			var f: Array = by[k][2][0]
			print("SHIMMER   %3d, %5.1f m2  %s: e.g. %.2f m2 at %s facing %s, sizes %s and %s" % [by[k][0], by[k][1], k, f[0], f[3].snapped(Vector3.ONE * 0.1), f[1]["n"].snapped(Vector3.ONE * 0.1),
				_size(f[1]), _size(f[2])])

func _size(f: Dictionary) -> Vector3:
	return ((f["t"] as Transform3D).basis.get_scale() * 2.0).snapped(Vector3.ONE * 0.01)

func _quad(f: Dictionary, from: Vector3, e1: Vector3, e2: Vector3) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p: Vector3 = f["at"] + f["u"] * c.x + f["v"] * c.y - from
		out.append(Vector2(p.dot(e1), p.dot(e2)))
	return out

func _who(m: Node, w: Node) -> String:
	var names := []
	var up := m.get_parent()
	while up and up != w:
		names.append(up.get_script().resource_path.get_file().get_slice(".", 0) if up.get_script() else (String(up.name) if not String(up.name).begins_with("@") else up.get_class()))
		up = up.get_parent()
	return "/".join(names) if names.size() else "world"
