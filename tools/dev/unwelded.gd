extends RefCounted
## Which still pieces of CC_WORLD the joining (scripts/world/weld.gd) left alone, and why: owner, reason, how many.
func run(L) -> void:
	L.get_viewport().disable_3d = true
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 5.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		for k in 6000:
			if w.has_node("Weld") and w.get_node("Weld")._stage == Weld.Stage.DONE: break
			await L.get_tree().process_frame
		var weld := Weld.new()
		for n in L.get_tree().root.find_children("*", "", true, false):
			if n.get_script() != null and not n is Weld: weld._look_in(n)
		var rows := {}
		var all := 0
		for m: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
			if not m.is_visible_in_tree() or m.get_parent() is Weld or m.mesh == null: continue
			all += 1
			var who := ""
			var up: Node = m
			while up and up != w and who == "":
				if up.get_script(): who = up.get_script().resource_path.get_file().get_slice(".", 0)
				up = up.get_parent()
			var why := _why(weld, m, w)
			var key := "%-14s %s" % [who, why]
			if not rows.has(key): rows[key] = [0, 0, {}]
			rows[key][0] += 1
			rows[key][1] += m.mesh.get_surface_count()
			var what := "%s %s" % [m.mesh.resource_path.get_file().get_slice(".", 0), String(m.name).rstrip("0123456789") if not String(m.name).begins_with("@") else m.mesh.get_class()]
			rows[key][2][what] = rows[key][2].get(what, 0) + 1
		weld.free()
		var keys := rows.keys()
		keys.sort_custom(func(x, y): return rows[x][1] > rows[y][1])
		print("UNWELDED ", id, ": ", all, " pieces are drawn one by one")
		for k in keys.slice(0, 40).filter(func(k): return "parent held" in k or "paint of" in k or "alone" in k or "no shared" in k):
			var most: Array = rows[k][2].keys()
			most.sort_custom(func(x, y): return rows[k][2][x] > rows[k][2][y])
			print("UNWELDED  %4d pieces %4d surfaces  %s   %s" % [rows[k][0], rows[k][1], k, ", ".join(most.slice(0, 4).map(func(x): return "%d %s" % [rows[k][2][x], x]))])

func _why(weld: Weld, m: MeshInstance3D, scene: Node) -> String:
	if m.get_script() != null: return "own script"
	if m.skin != null: return "skin"
	if m.get_child_count() > 0: return "has children"
	var p: Node = m
	while p != null and p != scene:
		if weld._held.has(p): return "held" if p == m else "parent held: %s%s" % [p.name if not String(p.name).begins_with("@") else p.get_class(), " (%s)" % p.get_script().resource_path.get_file() if p.get_script() else ""]
		for g in p.get_groups():
			if g != "house" and not String(g).begins_with("_"): return "group " + g
		if p != m:
			var home := p.get_parent() == scene or p.get_parent() is Frontier
			if p.get_script() != null and not home: return "under a script " + p.get_script().resource_path.get_file()
			if p is CharacterBody3D or p is AnimatableBody3D or p is RigidBody3D or p is Area3D or not p is Node3D: return "on a body " + p.get_class()
		p = p.get_parent()
	if m.mesh.get_surface_count() != 1: return "several surfaces"
	var s := m.material_override as ShaderMaterial
	if s == null: return "no shared paint"
	if not String(m.name).begins_with("@"): return "has a name"
	if m.mesh.get_aabb().size.length() * m.global_basis.get_scale().x > Weld.BIG: return "large"
	if m.transparency > 0.0 or m.visibility_range_begin > 0.0: return "see-through"
	if weld._home(m, scene): return "alone of its kind"
	if s.shader == Surf.SHADER: return "paint of its own" if not Surf.shared(s) else "paint mode %s" % s.get_shader_parameter("mode")
	return "paint of its own, " + s.shader.resource_path.get_file()
