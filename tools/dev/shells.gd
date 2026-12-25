extends RefCounted
## Things whose solid part is much smaller than they look, so that Jax and the camera can get inside them. Every body with a model in it is
## compared with the model: how much wider and higher it is than what can be bumped into. Run with STEP=tools/dev/shells.gd aud.sh worlds…

const FINE := ["tuppence", "signpost", "bush", "blossom", "canopy", "cart", "prop_tent", "bow_wagon", "wayfarer_tent", "tree_hut", "turbine", "sky_whale", "cloud_boat", "sat_dish", "prop_floodlight", "burrow",
	"prop_campfire", "moth_lamp", "generator", "ruin_wall", "ruin_column", "ruin_head", "parcel_heap"]

func _reach(b: AABB, a: AABB) -> float:
	return maxf(maxf(b.position.x - a.position.x, a.end.x - b.end.x), maxf(b.position.z - a.position.z, a.end.z - b.end.z))

func run(L) -> void:
	L.get_viewport().disable_3d = true
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 6.0, "hud": false})
	var seen := {}
	for b: StaticBody3D in w.find_children("*", "StaticBody3D", true, false):
		var hard := AABB()
		var look := AABB()
		var any := false
		var what := ""
		for c in b.get_children():
			if c is CollisionShape3D and c.shape and not c.disabled:
				var box: AABB = (c.shape as Shape3D).get_debug_mesh().get_aabb()
				box = c.global_transform * box
				hard = box if hard.size == Vector3.ZERO else hard.merge(box)
		for m in b.find_children("*", "MeshInstance3D", true, false):
			if m.mesh and m.is_visible_in_tree() and not m.mesh.resource_path.is_empty() and not String(m.name).begins_with("Shade"):
				var box: AABB = m.global_transform * m.get_aabb()
				look = box if not any else look.merge(box)
				what = m.mesh.resource_path.get_file().get_slice(".", 0) if what == "" else what
				any = true
		# These get their own shape once the level has settled (Tidy.EXACT), and what is thin or out of reach is no matter
		if not any or hard.size == Vector3.ZERO or look.size.y < 1.6 or what in Tidy.EXACT or what in FINE:
			continue
		var out := _reach(hard, look)
		if out > 0.9 and look.position.y < hard.end.y:
			seen[what] = [maxf(out, seen.get(what, [0.0])[0]), look.get_center().round(), look.size.snapped(Vector3.ONE * 0.1), hard.size.snapped(Vector3.ONE * 0.1), seen.get(what, [0, 0, 0, 0, 0])[4] + 1]
	for k in seen:
		print("AUDIT|%s|shell|%s|sticks out %.1f m|%d of them, one at %s|looks %s, is %s" % [id, k, seen[k][0], seen[k][4], seen[k][1], seen[k][2], seen[k][3]])
	print("AUDITED ", id)
