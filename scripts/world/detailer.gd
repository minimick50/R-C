class_name Detailer
extends RefCounted
## Goes over a finished level once and works detail into its big plain boxes: ribs, vents, hatches, pipes and lights on
## Krell steel, and pilasters, plinths and cornices on dressed stone. Doors, windows and signs that a level has already put
## on a wall are left alone. All of it is one mesh per box and has no collision.


static func run(scene: Node) -> void:
	if scene == null or scene.has_meta("detailed_level"):
		return
	scene.set_meta("detailed_level", true)
	var stone := Surf.texture("paving")
	var done := 0
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not (mi.mesh is ArrayMesh) or mi.scale != Vector3.ONE or not (mi.material_override is ShaderMaterial):
			continue
		var m := mi.material_override as ShaderMaterial
		var tint: Variant = m.get_shader_parameter("tint")
		if not (tint is Color) or m.get_shader_parameter("mode") != 0:
			continue
		var size := mi.mesh.get_aabb().size
		if size.y < 2.2 or maxf(size.x, size.z) < 2.2 or maxf(size.x, size.z) > 90.0 or size.y > 40.0 or mi.mesh.surface_get_array_len(0) > 200:
			continue
		var c := tint as Color
		var steel: bool = float(m.get_shader_parameter("metal")) >= 0.3 and c.s < 0.4 and c.v > 0.16 and c.v < 0.6
		var masonry: bool = m.get_shader_parameter("surface") == stone
		if not steel and not masonry or _busy(mi, scene):
			continue
		_dress(mi, size, c, steel)
		done += 1
	if done > 0:
		print("Detailed %d walls" % done)

## Part of something that moves or fights, or already dressed.
static func _busy(mi: Node, scene: Node) -> bool:
	var p := mi.get_parent()
	while p != null and p != scene:
		if p.has_meta("detailed") or p is Frontier or p is CharacterBody3D or p.is_in_group("boss") or p.is_in_group("enemy") or p.is_in_group("damageable"):
			return true
		p = p.get_parent()
	return false

static func _dress(mi: MeshInstance3D, size: Vector3, c: Color, steel: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash((mi.global_position * 10.0).round())
	# What is already on the walls, in this box's own space
	var others: Array[AABB] = []
	var inv := mi.global_transform.affine_inverse()
	for group in [mi.get_parent().get_children(), mi.get_children()]:
		for o in group:
			var om := o as MeshInstance3D
			if om == null or om == mi or om.mesh == null:
				continue
			var b: AABB = (inv * om.global_transform) * om.mesh.get_aabb()
			if b.size.x > size.x * 0.97 and b.size.z > size.z * 0.97:
				continue          # a band or a roof that goes all the way round
			others.append(b.grow(0.12))
	var kits := {}                # material name -> SurfaceTool
	for side in 4:
		var wide: float = size.x if side % 2 == 0 else size.z
		var deep: float = size.z if side % 2 == 0 else size.x
		if wide < 2.2:
			continue
		var f := Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
		var put := func(kit: String, s: Vector3, at: Vector3, tilt := 0.0):
			var t := f * Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(at.x, at.y, deep * 0.5 + at.z))
			var box: AABB = t * AABB(-s * 0.5, s)
			for o in others:
				if o.intersects(box):
					return
			if not kits.has(kit):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				kits[kit] = st
			(kits[kit] as SurfaceTool).append_from(Build.bevel_box(s), 0, t)
		if steel:
			_steel(put, rng, wide, size.y)
		else:
			_stone(put, wide, size.y)
	if kits.is_empty():
		return
	var mesh := ArrayMesh.new()
	var mats := {
		"rib": Build.mat(c.lightened(0.12), 0.42, 0.75), "dark": Build.mat(Color(0.12, 0.13, 0.15), 0.6, 0.3),
		"panel": Surf.make("plates", c.lightened(0.05), 0.45, 0.6),
		"warm": Surf.glow(Color(1.0, 0.74, 0.36), 1.8), "cool": Surf.glow(Color(0.45, 0.9, 1.0), 1.6), "red": Surf.glow(Color(1.0, 0.32, 0.25), 2.0),
		"trim": Surf.make("masonry", c.lightened(0.1), 0.85, 0.0), "shade": Surf.make("masonry", c.darkened(0.18), 0.9, 0.0),
		"glyph": Surf.make("glyph", c.darkened(0.05), 0.7, 0.0),
	}
	for k in kits:
		(kits[k] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mats[k])
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.name = "Detail"
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.visibility_range_end = 130.0
	mi.add_child(out)

static func _steel(put: Callable, rng: RandomNumberGenerator, wide: float, high: float) -> void:
	var bays := maxi(1, int(round(wide / 2.5)))
	var bw := wide / bays
	var floors := maxi(1, int(round(high / 3.4)))
	var fh := high / floors
	for k in bays + 1:
		var x := clampf(-wide * 0.5 + k * bw, -wide * 0.5 + 0.14, wide * 0.5 - 0.14)
		for j in floors * 2:
			put.call("rib", Vector3(0.24, fh * 0.5 - 0.02, 0.16), Vector3(x, -high * 0.5 + (j + 0.5) * fh * 0.5, 0.05))
	for k in bays:
		var x := -wide * 0.5 + (k + 0.5) * bw
		put.call("dark", Vector3(bw - 0.26, 0.34, 0.12), Vector3(x, -high * 0.5 + 0.2, 0.04))
		for j in floors:
			var y := -high * 0.5 + (j + 0.5) * fh
			if j > 0:
				put.call("rib", Vector3(bw - 0.26, 0.18, 0.12), Vector3(x, y - fh * 0.5, 0.04))
			var w := bw * 0.66
			match rng.randi() % 7:
				0, 1:     # a raised panel, bolted at the corners
					put.call("panel", Vector3(w, fh * 0.55, 0.07), Vector3(x, y, 0.03))
					for e in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
						put.call("rib", Vector3(0.09, 0.09, 0.06), Vector3(x + e.x * w * 0.43, y + e.y * fh * 0.23, 0.08))
				2:        # a vent
					put.call("dark", Vector3(w, fh * 0.34, 0.06), Vector3(x, y - fh * 0.08, 0.03))
					for s in 5:
						put.call("rib", Vector3(w * 0.94, 0.06, 0.13), Vector3(x, y - fh * 0.08 - fh * 0.13 + s * fh * 0.065, 0.06), 0.5)
				3:        # a strip light
					put.call("dark", Vector3(0.3, fh * 0.5, 0.1), Vector3(x, y, 0.03))
					put.call("cool" if rng.randf() < 0.5 else "warm", Vector3(0.13, fh * 0.44, 0.06), Vector3(x, y, 0.09))
				4:        # pipes
					for s in 3:
						put.call("rib", Vector3(0.13, fh - 0.2, 0.13), Vector3(x - 0.24 + s * 0.24, y, 0.07))
					for s in 2:
						put.call("dark", Vector3(0.78, 0.12, 0.2), Vector3(x, y - fh * 0.25 + s * fh * 0.5, 0.07))
				5:        # a service hatch with a lamp
					put.call("dark", Vector3(0.95, 1.15, 0.05), Vector3(x, y - fh * 0.1, 0.02))
					put.call("panel", Vector3(0.82, 1.02, 0.08), Vector3(x, y - fh * 0.1, 0.05))
					put.call("rib", Vector3(0.07, 0.32, 0.1), Vector3(x + 0.27, y - fh * 0.1, 0.1))
					put.call("red" if rng.randf() < 0.4 else "warm", Vector3(0.24, 0.1, 0.1), Vector3(x, y - fh * 0.1 + 0.74, 0.06))
				_:
					put.call("rib", Vector3(w, 0.1, 0.08), Vector3(x, y + fh * 0.12, 0.03))
					put.call("rib", Vector3(w, 0.1, 0.08), Vector3(x, y - fh * 0.12, 0.03))

static func _stone(put: Callable, wide: float, high: float) -> void:
	var bays := maxi(1, int(round(wide / 3.6)))
	var bw := wide / bays
	for k in bays + 1:
		var x := clampf(-wide * 0.5 + k * bw, -wide * 0.5 + 0.28, wide * 0.5 - 0.28)
		put.call("trim", Vector3(0.56, high - 0.7, 0.24), Vector3(x, -0.05, 0.08))
		put.call("trim", Vector3(0.76, 0.3, 0.36), Vector3(x, high * 0.5 - 0.5, 0.1))
	for k in bays:
		var x := -wide * 0.5 + (k + 0.5) * bw
		put.call("shade", Vector3(bw + 0.02, 0.5, 0.36), Vector3(x, -high * 0.5 + 0.25, 0.08))
		put.call("trim", Vector3(bw + 0.02, 0.32, 0.44), Vector3(x, high * 0.5 - 0.16, 0.1))
		if high > 2.8 and bw > 1.8:
			put.call("glyph", Vector3(bw - 1.3, 0.62, 0.1), Vector3(x, high * 0.5 - 1.0, 0.03))
			put.call("shade", Vector3(bw - 1.3, 0.1, 0.16), Vector3(x, high * 0.5 - 1.4, 0.05))
